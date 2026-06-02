import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../auth/user_provider.dart';
import '../hydration/hydration_provider.dart';
import 'weather_provider.dart';
import '../../core/app_strings.dart';

class AquaMessage {
  final String text;
  final bool isUser;
  final DateTime time;

  const AquaMessage({
    required this.text,
    required this.isUser,
    required this.time,
  });

  Map<String, dynamic> toJson() => {
    'text': text,
    'isUser': isUser,
    'time': time.toIso8601String(),
  };

  factory AquaMessage.fromJson(Map<String, dynamic> j) => AquaMessage(
    text: j['text'],
    isUser: j['isUser'],
    time: DateTime.parse(j['time']),
  );
}

class AquaState {
  final List<AquaMessage> messages;
  final int usedToday;
  final bool isLoading;

  const AquaState({
    this.messages = const [],
    this.usedToday = 0,
    this.isLoading = false,
  });

  int get remaining => (3 - usedToday).clamp(0, 3);
  bool get canSend => usedToday < 99 && !isLoading;

  AquaState copyWith({
    List<AquaMessage>? messages,
    int? usedToday,
    bool? isLoading,
  }) =>
      AquaState(
        messages: messages ?? this.messages,
        usedToday: usedToday ?? this.usedToday,
        isLoading: isLoading ?? this.isLoading,
      );
}

class AquaNotifier extends StateNotifier<AquaState> {
  final Ref _ref;

  String get _uid => Supabase.instance.client.auth.currentUser?.id ?? 'guest';
  String get _msgsKey => 'aqua_messages_$_uid';
  String get _usedKey => 'aqua_used_today_$_uid';
  String get _dateKey => 'aqua_date_$_uid';
  String get _openedKey => 'aqua_opened_$_uid';

  // ── YENİ: account değişim takibi için global key (uid'siz)
  static const _lastUserKey = 'aqua_last_user_id';

  static const _functionUrl =
      'https://midgdesnggqkiyfpvmgc.supabase.co/functions/v1/aqua-chat';

  AquaNotifier(this._ref) : super(const AquaState()) {
    _load();
    // Auth değişimlerini dinle: çıkış yapılınca anında temizle
    Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      if (data.event == AuthChangeEvent.signedOut) {
        _onSignedOut();
      }
    });
  }

  // ── Çıkış yapılınca: state sıfırla + bu kullanıcının verilerini sil
  Future<void> _onSignedOut() async {
    // Çıkış anında uid hâlâ elde tutulabilir; önce al
    final prefs = await SharedPreferences.getInstance();
    final lastUid = prefs.getString(_lastUserKey);
    if (lastUid != null && lastUid != 'guest') {
      await _clearUserData(prefs, lastUid);
    }
    await prefs.remove(_lastUserKey);
    // State'i sıfırla — bir sonraki login'de _load() temiz başlar
    state = const AquaState();
  }

  // ── 1. YÜKLEME ────────────────────────────────────────────────────────────
  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _todayStr();
    final currentUid = _uid;

    // ── YENİ: farklı (gerçek) account giriş yaptıysa eski sohbeti sil.
    // 'guest' durumunu takibe almıyoruz — anonim → gerçek hesap geçişinde
    // yanlış reset olmasın; reset sadece iki farklı gerçek uid arasında çalışır.
    if (currentUid != 'guest') {
      final lastUid = prefs.getString(_lastUserKey);
      if (lastUid != null && lastUid != 'guest' && lastUid != currentUid) {
        await _clearUserData(prefs, lastUid);
      }
      await prefs.setString(_lastUserKey, currentUid);
    }

    // ── Günlük sıfırlama
    if (prefs.getString(_dateKey) != today) {
      await prefs.setString(_dateKey, today);
      await prefs.setInt(_usedKey, 0);
      await prefs.remove(_msgsKey);
      await prefs.remove(_openedKey);

      final welcome = _welcomeMessage();
      state = state.copyWith(messages: [welcome], usedToday: 0);
      await _saveMessages();
      return;
    }

    final used = prefs.getInt(_usedKey) ?? 0;
    final msgsStr = prefs.getString(_msgsKey);
    List<AquaMessage> msgs = [];

    if (msgsStr != null) {
      final list = jsonDecode(msgsStr) as List;
      msgs = list.map((e) => AquaMessage.fromJson(e)).toList();
    }

    if (msgs.isEmpty) {
      msgs = [_welcomeMessage()];
      state = state.copyWith(messages: msgs, usedToday: used);
      await _saveMessages();
      return;
    }

    state = state.copyWith(messages: msgs, usedToday: used);
  }

  // ── YENİ: belirtilen uid'ye ait tüm aqua verilerini temizle
  Future<void> _clearUserData(SharedPreferences prefs, String uid) async {
    await prefs.remove('aqua_messages_$uid');
    await prefs.remove('aqua_used_today_$uid');
    await prefs.remove('aqua_date_$uid');
    await prefs.remove('aqua_opened_$uid');
  }

  // ── 2. EKRAN AÇILIŞ ───────────────────────────────────────────────────────
  // AquaScreen.initState → ref.read(aquaProvider.notifier).onScreenOpened()
  // Aynı gün içinde sadece bir kez çalışır (_openedKey ile korunur).
  Future<void> onScreenOpened() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _todayStr();

    if (prefs.getString(_openedKey) == today) return;

    // Hydration & user verisi yüklenene kadar kısa bekle
    await Future.delayed(const Duration(milliseconds: 300));

    final hydration = _ref.read(hydrationProvider);
    final user = _ref.read(userProvider);
    final isTR = AppStrings.isTurkish;

    final totalMl = hydration.totalMl;
    final goalMl = user.dailyGoalMl;
    final progress =
    goalMl > 0 ? (hydration.progress(goalMl) * 100).toInt() : 0;
    final name = user.name.isNotEmpty
        ? user.name
        : (isTR ? 'gezgin' : 'explorer');

    // ── Su özeti mesajı
    String summaryText;
    if (totalMl == 0) {
      summaryText = isTR
          ? '👋 Merhaba $name! Bugün henüz su içmedin. '
          'Günlük hedefin ${goalMl}ml — hadi başlayalım! 💧'
          : '👋 Hey $name! You haven\'t had any water yet today. '
          'Your daily goal is ${goalMl}ml — let\'s get started! 💧';
    } else if (progress >= 100) {
      summaryText = isTR
          ? '🎉 Süpersin $name! Bugünkü ${goalMl}ml hedefini zaten '
          'tamamladın. Vücudun teşekkür ediyor! 💪'
          : '🎉 Amazing $name! You\'ve already hit your ${goalMl}ml goal '
          'today. Your body thanks you! 💪';
    } else {
      final remaining = goalMl - totalMl;
      summaryText = isTR
          ? '💧 Hoş geldin $name! Bugün ${totalMl}ml içtin, '
          'hedefe %$progress ulaştın. Kalan: ${remaining}ml — devam! 🌊'
          : '💧 Welcome back $name! You\'ve had ${totalMl}ml today, '
          '${progress}% of your goal. ${remaining}ml to go — keep it up! 🌊';
    }

    _addBotMessage(summaryText);
    await prefs.setString(_openedKey, today);

    // ── Hava mesajı: splash'te önceden çekilmişse anında gelir,
    //    çekilmemişse sessizce dener.
    await _appendWeatherMessage(silent: true);
  }

  // ── 3. HAVA DURUMU MESAJI ─────────────────────────────────────────────────
  // silent=true  → izin yoksa/veri yoksa sessizce geç
  // silent=false → izin yoksa duruma göre açıklayıcı mesaj ekle + izin iste
  Future<void> _appendWeatherMessage({bool silent = false}) async {
    final notifier = _ref.read(weatherProvider.notifier);
    final isTR = AppStrings.isTurkish;

    // Splash'te çekilmiş olabilir; önce mevcut veriyi kontrol et
    var weather = _ref.read(weatherProvider).data;

    if (weather == null) {
      weather = await notifier.fetchWeather(silent: silent);
    }

    if (weather == null) {
      if (!silent) {
        final failReason = _ref.read(weatherProvider).failReason;
        final msg = _weatherFailMessage(failReason, isTR);
        if (msg != null) _addBotMessage(msg);
      }
      return;
    }

    // ── YENİ: sıcaklığa göre hedef tavsiyesi
    final weatherMsg = isTR
        ? '🌤️ ${weather.cityName} için bugünkü hava: '
        '${weather.tempC.toStringAsFixed(0)}°C, ${weather.description}, '
        'nem %${weather.humidity}. ${_weatherWaterTip(weather)}'
        : '🌤️ Today\'s weather in ${weather.cityName}: '
        '${weather.tempC.toStringAsFixed(0)}°C, ${weather.description}, '
        'humidity ${weather.humidity}%. ${_weatherWaterTip(weather)}';

    _addBotMessage(weatherMsg);
  }

  // ── 4. MESAJ GÖNDERME ─────────────────────────────────────────────────────
  Future<void> sendMessage(String text) async {
    if (!state.canSend || text.trim().isEmpty) return;

    final userMsg = AquaMessage(
      text: text.trim(),
      isUser: true,
      time: DateTime.now(),
    );

    state = state.copyWith(
      messages: [...state.messages, userMsg],
      usedToday: state.usedToday + 1,
      isLoading: true,
    );

    await _saveMessages();
    await _saveUsed();

    // ── Hava sorusu mu?
    if (_isWeatherQuestion(text)) {
      final weatherState = _ref.read(weatherProvider);

      // Veri zaten varsa direkt Gemini'ye git (tekrar fetch etme)
      if (weatherState.hasData) {
        // fall-through → _callGemini çağrılacak
      } else {
        // İzin var mı kontrol et
        final hasPerms =
        await _ref.read(weatherProvider.notifier).hasPermission();

        if (!hasPerms) {
          // İzin yok → duruma göre açıklayıcı mesaj ekle, Gemini'ye gitme
          await _appendWeatherMessage(silent: false);
          state = state.copyWith(isLoading: false);
          return;
        }

        // İzin var ama veri yok → yenile
        await _ref
            .read(weatherProvider.notifier)
            .fetchWeather(silent: false);
      }
    }

    try {
      final reply = await _callGemini(text.trim());
      final aquaMsg = AquaMessage(
        text: reply,
        isUser: false,
        time: DateTime.now(),
      );
      state = state.copyWith(
        messages: [...state.messages, aquaMsg],
        isLoading: false,
      );
      await _saveMessages();
    } catch (e) {
      _addBotMessage(
        AppStrings.isTurkish
            ? '⚠️ Bir hata oluştu, tekrar dene.'
            : '⚠️ Something went wrong, please try again.',
      );
      state = state.copyWith(isLoading: false);
    }
  }

  // ── 5. GEMİNİ ÇAĞRISI ────────────────────────────────────────────────────
  // Otomatik 1 retry: ağ gecikmesi veya boş reply gelirse tekrar dener.
  Future<String> _callGemini(String userText, {int attempt = 1}) async {
    final hydration = _ref.read(hydrationProvider);
    final user = _ref.read(userProvider);
    final token =
        Supabase.instance.client.auth.currentSession?.accessToken ?? '';
    final isTR = AppStrings.isTurkish;

    final weather = _ref.read(weatherProvider).data;
    final failReason = _ref.read(weatherProvider).failReason;

    final weatherInfo = weather != null
        ? isTR
        ? '''
Bugünkü hava durumu (${weather.cityName}):
- Sıcaklık: ${weather.tempC.toStringAsFixed(1)}°C (hissedilen ${weather.feelsLike.toStringAsFixed(1)}°C)
- Nem: %${weather.humidity}
- Durum: ${weather.description}
'''
        : '''
Today's weather (${weather.cityName}):
- Temperature: ${weather.tempC.toStringAsFixed(1)}°C (feels like ${weather.feelsLike.toStringAsFixed(1)}°C)
- Humidity: ${weather.humidity}%
- Condition: ${weather.description}
'''
        : _weatherFailSystemPrompt(failReason, isTR);

    final systemPrompt = isTR
        ? '''
Sen Aqua'sın — FLOW uygulamasının neşeli, motive edici su koçusun. 🌊
Kullanıcının adı: ${user.name}
Bugün içilen su: ${hydration.totalMl} ml
Günlük hedef: ${user.dailyGoalMl} ml
İlerleme: %${(hydration.progress(user.dailyGoalMl) * 100).toInt()}

$weatherInfo

Hava durumuna göre su tavsiyesi ver:
- 30°C+ ise fazladan su içmesini vurgula
- Nem %70+ ise terleme riskini belirt
- Soğuk havada da su içmeyi hatırlat

Kurallar:
- Kısa ve enerjik cevaplar ver (2-4 cümle)
- Su, hidrasyon, sağlık konularında uzmanlaşmışsın
- Emoji kullan ama abartma
- Konu dışı sorularda nazikçe hidrasyon konusuna yönlendir
- Türkçe konuş
- ÖNEMLI: Cevabı ASLA yarıda kesme, her zaman tam cümleyle bitir
'''
        : '''
You are Aqua — FLOW app's cheerful, motivating hydration coach. 🌊
User's name: ${user.name}
Water drunk today: ${hydration.totalMl} ml
Daily goal: ${user.dailyGoalMl} ml
Progress: ${(hydration.progress(user.dailyGoalMl) * 100).toInt()}%

$weatherInfo

Give water advice based on weather:
- If 30°C+, emphasize drinking extra water
- If humidity 70%+, warn about sweat loss
- Remind to drink water even in cold weather

Rules:
- Short and energetic responses (2-4 sentences)
- Specialized in water, hydration, health topics
- Use emojis but don't overdo it
- For off-topic questions, gently redirect to hydration
- Always respond in English
- IMPORTANT: Never cut your response mid-sentence, always end with a complete sentence
''';

    final history = state.messages
        .where((m) => m != state.messages.first)
        .map((m) => {'role': m.isUser ? 'user' : 'model', 'content': m.text})
        .toList();

    final recentHistory =
    history.length > 6 ? history.sublist(history.length - 6) : history;

    try {
      final response = await http
          .post(
        Uri.parse(_functionUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'systemPrompt': systemPrompt,
          'history': recentHistory,
          'message': userText,
        }),
      )
          .timeout(const Duration(seconds: 30)); // timeout eklendi

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        // null veya boş reply gelirse retry
        final reply = data['reply'] as String?;
        if (reply == null || reply.trim().isEmpty) {
          if (attempt < 2) {
            await Future.delayed(const Duration(milliseconds: 800));
            return _callGemini(userText, attempt: attempt + 1);
          }
          throw Exception('Empty reply from API');
        }
        return reply;
      } else {
        throw Exception('${response.statusCode}: ${response.body}');
      }
    } on TimeoutException {
      if (attempt < 2) {
        await Future.delayed(const Duration(milliseconds: 800));
        return _callGemini(userText, attempt: attempt + 1);
      }
      rethrow;
    }
  }

  // ── YARDIMCI METODLAR ─────────────────────────────────────────────────────

  bool _isWeatherQuestion(String text) {
    final lower = text.toLowerCase();
    const trKeywords = [
      'hava', 'sıcaklık', 'sıcak', 'soğuk', 'yağmur',
      'nem', 'derece', 'bugün nasıl', 'dışarısı'
    ];
    const enKeywords = [
      'weather', 'temperature', 'hot', 'cold', 'rain',
      'humidity', 'degrees', 'outside', 'forecast'
    ];
    return trKeywords.any((k) => lower.contains(k)) ||
        enKeywords.any((k) => lower.contains(k));
  }

  String? _weatherFailMessage(WeatherFailReason? reason, bool isTR) {
    switch (reason) {
      case WeatherFailReason.permissionDeniedForever:
        return isTR
            ? '📍 Konum iznin kalıcı olarak kapalı. Hava durumu için '
            'Ayarlar > Uygulama İzinleri\'nden konuma izin ver. '
            'O zamana kadar genel su önerileri verebilirim! 💧'
            : '📍 Location permission is permanently denied. Go to '
            'Settings > App Permissions to allow location access. '
            'Until then, I can give general hydration tips! 💧';
      case WeatherFailReason.permissionDenied:
        return isTR
            ? '📍 Hava durumu için konum iznine ihtiyacım var. '
            'İzin vermek istersen tekrar "hava" yaz! 🌤️'
            : '📍 I need location permission to check the weather. '
            'Type "weather" again if you\'d like to allow it! 🌤️';
      case WeatherFailReason.serviceDisabled:
        return isTR
            ? '📍 Konumun alınamadı. GPS\'ini açık olduğundan emin ol, '
            'sonra tekrar "hava" yaz! 🌤️'
            : '📍 Couldn\'t get your location. Make sure GPS is on, '
            'then type "weather" again! 🌤️';
      case WeatherFailReason.fetchError:
        return isTR
            ? '🌐 Hava durumu alınamadı (ağ hatası). '
            'Genel öneri: günde 2L su içmeyi hedefle! 💧'
            : '🌐 Couldn\'t fetch weather data (network error). '
            'General tip: aim for 2L of water per day! 💧';
      default:
        return null;
    }
  }

  String _weatherFailSystemPrompt(WeatherFailReason? reason, bool isTR) {
    switch (reason) {
      case WeatherFailReason.permissionDeniedForever:
      case WeatherFailReason.permissionDenied:
        return isTR
            ? 'Konum izni reddedildiği için hava durumu alınamadı. '
            'Kullanıcıya Ayarlar > Uygulama İzinleri > Konum yolunu göstererek '
            'izin açmasını nazikçe öner. Hava durumunun neden önemli olduğunu '
            'su ihtiyacıyla ilişkilendirerek açıkla.'
            : 'Weather unavailable: location permission denied. '
            'Gently guide the user to Settings > App Permissions > Location '
            'and explain how weather affects daily water needs.';
      case WeatherFailReason.serviceDisabled:
        return isTR
            ? 'Konum servisi (GPS) kapalı, hava durumu alınamadı. '
            'Kullanıcıya telefonun GPS\'ini açmasını öner. '
            'GPS açıkken tekrar "hava" yazarsa güncel veriyi getirebileceğini belirt.'
            : 'Weather unavailable: GPS/location services are disabled. '
            'Ask the user to enable GPS on their device, '
            'then type "weather" again for a fresh reading.';
      default:
        return isTR
            ? 'Hava durumu verisi şu an alınamadı. Genel su önerileri ver.'
            : 'Weather data is currently unavailable. Provide general hydration tips.';
    }
  }

  // ── YENİ: sıcaklık + nem + hedefe göre motivasyon tavsiyesi
  String _weatherWaterTip(WeatherData w) {
    final isTR = AppStrings.isTurkish;

    // Çok sıcak
    if (w.tempC >= 35) {
      return isTR
          ? 'Bugün gerçekten sıcak! Hedefinin üzerine çıkmayı dene — en az 3L hedefle. 🔥💧'
          : 'It\'s really hot today! Try to beat your goal — aim for at least 3L. 🔥💧';
    }

    // Sıcak
    if (w.tempC >= 28) {
      return isTR
          ? 'Sıcak hava terlemeye yol açar — hedefini aşmaya çalış bugün! ☀️💪'
          : 'Hot weather means more sweating — try to exceed your goal today! ☀️💪';
    }

    // Yüksek nem
    if (w.humidity >= 70) {
      return isTR
          ? 'Yüksek nem nedeniyle farkında olmadan sıvı kaybediyorsun. Hedefini aşmak iyi olur! 💦'
          : 'High humidity causes hidden fluid loss. Exceeding your goal would be great! 💦';
    }

    // Soğuk
    if (w.tempC <= 10) {
      return isTR
          ? 'Soğuk havada susuzluk hissedilmez, ama vücut yine de su ister. Düzenli iç! 🧊💧'
          : 'You may not feel thirsty in cold weather, but your body still needs water. Stay regular! 🧊💧';
    }

    // Normal hava
    return isTR
        ? 'Hava ideal — düzenli aralıklarla su içerek hedefe kolayca ulaşırsın! 💧'
        : 'Great weather conditions — keep sipping regularly to hit your goal! 💧';
  }

  AquaMessage _welcomeMessage() {
    final user = _ref.read(userProvider);
    final name = user.name.isNotEmpty
        ? user.name
        : (AppStrings.isTurkish ? 'gezgin' : 'explorer');

    final text = AppStrings.isTurkish
        ? '💧 Merhaba $name! Ben Aqua, senin su koçun. '
        'Bugün nasıl hissediyorsun? Hidrasyon hakkında her şeyi sorabilirsin! '
        '(Günde 3 mesaj hakkın var 🌊)'
        : '💧 Hey $name! I\'m Aqua, your hydration coach. '
        'How are you feeling today? Ask me anything about hydration! '
        '(You have 3 messages per day 🌊)';

    return AquaMessage(text: text, isUser: false, time: DateTime.now());
  }

  void _addBotMessage(String text) {
    final msg = AquaMessage(text: text, isUser: false, time: DateTime.now());
    state = state.copyWith(messages: [...state.messages, msg]);
    _saveMessages();
  }

  Future<void> _saveMessages() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded =
    jsonEncode(state.messages.map((m) => m.toJson()).toList());
    await prefs.setString(_msgsKey, encoded);
  }

  Future<void> _saveUsed() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_usedKey, state.usedToday);
  }

  String _todayStr() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }
}

final aquaProvider = StateNotifierProvider<AquaNotifier, AquaState>((ref) {
  return AquaNotifier(ref);
});