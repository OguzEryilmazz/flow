import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/notification_manager.dart';
import '../../core/utils.dart';
import '../../data/models/water_log.dart';
import '../auth/user_provider.dart';

const _historyKey = 'water_history';

class HydrationState {
  final List<WaterLog> todayLogs;
  final int streakDays;
  final bool isLoading;

  const HydrationState({
    this.todayLogs = const [],
    this.streakDays = 0,
    this.isLoading = false,
  });

  int get totalMl => todayLogs.fold(0, (sum, log) => sum + log.amountMl);
  double progress(int goalMl) => AppUtils.clampProgress(totalMl / goalMl);
  int remaining(int goalMl) => (goalMl - totalMl).clamp(0, goalMl);

  HydrationState copyWith({
    List<WaterLog>? todayLogs,
    int? streakDays,
    bool? isLoading,
  }) =>
      HydrationState(
        todayLogs: todayLogs ?? this.todayLogs,
        streakDays: streakDays ?? this.streakDays,
        isLoading: isLoading ?? this.isLoading,
      );
}

class HydrationNotifier extends StateNotifier<HydrationState> {
  HydrationNotifier() : super(const HydrationState()) {
    _load();
  }

  String _uid() =>
      Supabase.instance.client.auth.currentUser?.id ?? 'anonymous';

  String get _logsKey => 'water_logs_v2_${_uid()}';
  String get _dateKey => 'water_logs_date_${_uid()}';
  String get _streakKey => 'streak_days_${_uid()}';

  /// Ana yükleme — önce Supabase, hata varsa SharedPreferences fallback
  Future<void> _load() async {
    state = state.copyWith(isLoading: true);

    final userId = Supabase.instance.client.auth.currentUser?.id;

    if (userId != null) {
      await _loadFromSupabase(userId);
    } else {
      await _loadFromLocal();
    }
  }

  /// Supabase'den bugünün loglarını çek
  Future<void> _loadFromSupabase(String userId) async {
    try {
      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      final todayEnd = todayStart.add(const Duration(days: 1));

      final response = await Supabase.instance.client
          .from('water_logs')
          .select('id, amount_ml, logged_at')
          .eq('user_id', userId)
          .gte('logged_at', todayStart.toIso8601String())
          .lt('logged_at', todayEnd.toIso8601String())
          .order('logged_at', ascending: true);

      final logs = (response as List).map((row) {
        return WaterLog(
          id: row['id'] as String,
          amountMl: row['amount_ml'] as int,
          loggedAt: DateTime.parse(row['logged_at'] as String).toLocal(),
        );
      }).toList();

      // Streak hesapla
      final streak = await _calculateStreak(userId);

      state = state.copyWith(
        todayLogs: logs,
        streakDays: streak,
        isLoading: false,
      );

      // Aynı zamanda locale de kaydet (offline fallback için)
      final prefs = await SharedPreferences.getInstance();
      final todayStr = '${now.year}-${now.month}-${now.day}';
      await prefs.setString(_dateKey, todayStr);
      await prefs.setString(
          _logsKey, jsonEncode(logs.map((l) => l.toJson()).toList()));
      await prefs.setInt(_streakKey, streak);
    } catch (e) {
      debugPrint('Supabase yükleme hatası: $e');
      // Supabase hata verirse locale düş
      await _loadFromLocal();
    }
  }

  /// Supabase'den son 7 günü okuyup streak hesapla
  Future<int> _calculateStreak(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final goalMl = prefs.getInt('daily_goal_ml_${_uid()}') ?? 2000;

      final sevenDaysAgo =
      DateTime.now().subtract(const Duration(days: 7));
      final todayStart = DateTime(
          DateTime.now().year, DateTime.now().month, DateTime.now().day);

      final response = await Supabase.instance.client
          .from('water_logs')
          .select('amount_ml, logged_at')
          .eq('user_id', userId)
          .gte('logged_at', sevenDaysAgo.toIso8601String())
          .lt('logged_at', todayStart.toIso8601String());

      // Günlük toplamları hesapla
      final Map<String, int> dailyTotals = {};
      for (final row in response as List) {
        final loggedAt =
        DateTime.parse(row['logged_at'] as String).toLocal();
        final key =
            '${loggedAt.year}-${loggedAt.month}-${loggedAt.day}';
        dailyTotals[key] =
            (dailyTotals[key] ?? 0) + (row['amount_ml'] as int);
      }

      // Geriye doğru sayarak kaç gün üst üste hedefe ulaşıldı
      int streak = 0;
      for (int i = 1; i <= 7; i++) {
        final date =
        DateTime.now().subtract(Duration(days: i));
        final key = '${date.year}-${date.month}-${date.day}';
        if ((dailyTotals[key] ?? 0) >= goalMl) {
          streak++;
        } else {
          break;
        }
      }
      return streak;
    } catch (_) {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_streakKey) ?? 0;
    }
  }

  /// SharedPreferences'tan yükle (offline / anonim)
  Future<void> _loadFromLocal() async {
    final prefs = await SharedPreferences.getInstance();

    final savedDate = prefs.getString(_dateKey);
    final now = DateTime.now();
    final todayStr = '${now.year}-${now.month}-${now.day}';

    if (savedDate != null && savedDate != todayStr) {
      await _updateStreak(prefs, savedDate, todayStr);
      await prefs.remove(_logsKey);
      await prefs.setString(_dateKey, todayStr);
      state = state.copyWith(isLoading: false, todayLogs: []);
      return;
    }

    if (savedDate == null) {
      await prefs.setString(_dateKey, todayStr);
    }

    final logsStr = prefs.getString(_logsKey);
    final streak = prefs.getInt(_streakKey) ?? 0;

    if (logsStr != null) {
      final list = jsonDecode(logsStr) as List;
      final logs = list
          .map((e) => WaterLog.fromJson(e as Map<String, dynamic>))
          .toList();
      state = state.copyWith(
          todayLogs: logs, streakDays: streak, isLoading: false);
    } else {
      state = state.copyWith(streakDays: streak, isLoading: false);
    }
  }

  /// Yeni kullanıcı giriş yaptığında çağrılır
  Future<void> reloadForUser() async {
    state = const HydrationState();
    await _load();
  }

  Future<void> _updateStreak(
      SharedPreferences prefs,
      String? savedDate,
      String todayStr,
      ) async {
    if (savedDate == null) {
      await prefs.setInt(_streakKey, 0);
      return;
    }

    final logsStr = prefs.getString(_logsKey);
    final goalMl = prefs.getInt('daily_goal_ml_${_uid()}') ??
        prefs.getInt('daily_goal_ml') ??
        2000;
    int dayTotal = 0;

    if (logsStr != null) {
      final list = jsonDecode(logsStr) as List;
      dayTotal =
          list.fold<int>(0, (sum, e) => sum + (e['amountMl'] as int));
    }

    final historyStr = prefs.getString('${_historyKey}_${_uid()}');
    final Map<String, dynamic> history = historyStr != null
        ? jsonDecode(historyStr) as Map<String, dynamic>
        : {};

    history[savedDate] = dayTotal;

    final cutoff = DateTime.now().subtract(const Duration(days: 30));
    history.removeWhere((key, _) {
      final date = DateTime.tryParse(key);
      return date == null || date.isBefore(cutoff);
    });

    await prefs.setString(
        '${_historyKey}_${_uid()}', jsonEncode(history));

    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final yesterdayStr =
        '${yesterday.year}-${yesterday.month}-${yesterday.day}';
    final goalReachedYesterday =
        savedDate == yesterdayStr && dayTotal >= goalMl;

    final currentStreak = prefs.getInt(_streakKey) ?? 0;
    final newStreak = goalReachedYesterday ? currentStreak + 1 : 0;
    await prefs.setInt(_streakKey, newStreak);
    state = state.copyWith(streakDays: newStreak);
  }

  Future<void> addWater(int ml, {bool isTurkish = true}) async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    String logId = DateTime.now().millisecondsSinceEpoch.toString();

    // Önce Supabase'e yaz, dönen id'yi al
    if (userId != null) {
      try {
        final response = await Supabase.instance.client
            .from('water_logs')
            .insert({
          'user_id': userId,
          'amount_ml': ml,
          'logged_at': DateTime.now().toIso8601String(),
        })
            .select('id')
            .single();
        logId = response['id'] as String;
      } catch (e) {
        debugPrint('Supabase water log hatası: $e');
      }
    }

    final log = WaterLog(
      id: logId,
      amountMl: ml,
      loggedAt: DateTime.now(),
    );
    final newLogs = [...state.todayLogs, log];
    state = state.copyWith(todayLogs: newLogs);

    // Locale de kaydet
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _logsKey, jsonEncode(newLogs.map((l) => l.toJson()).toList()));

    // Bildirimler
    final totalNow = newLogs.fold(0, (s, l) => s + l.amountMl);
    final goalMl = prefs.getInt('daily_goal_ml_${_uid()}') ??
        prefs.getInt('daily_goal_ml') ??
        2000;
    final remaining = (goalMl - totalNow).clamp(0, goalMl);

    if (totalNow >= goalMl) {
      await NotificationManager.notifyGoalCompleted(
          streakDays: state.streakDays, isTurkish: isTurkish);
    } else if (remaining <= 300 && remaining > 0) {
      await NotificationManager.notifyRemaining(
          remainingMl: remaining, isTurkish: isTurkish);
    }
  }

  Future<void> removeLastLog() async {
    if (state.todayLogs.isEmpty) return;
    final lastLog = state.todayLogs.last;

    // Supabase'den sil
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId != null) {
      try {
        await Supabase.instance.client
            .from('water_logs')
            .delete()
            .eq('id', lastLog.id);
      } catch (e) {
        debugPrint('Supabase silme hatası: $e');
      }
    }

    final newLogs = [...state.todayLogs]..removeLast();
    state = state.copyWith(todayLogs: newLogs);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _logsKey, jsonEncode(newLogs.map((l) => l.toJson()).toList()));
  }
}

final hydrationProvider =
StateNotifierProvider<HydrationNotifier, HydrationState>((ref) {
  return HydrationNotifier();
});

final todayProgressProvider = Provider<double>((ref) {
  final hydration = ref.watch(hydrationProvider);
  final user = ref.watch(userProvider);
  return hydration.progress(user.dailyGoalMl);
});

final todayTotalMlProvider = Provider<int>((ref) {
  return ref.watch(hydrationProvider).totalMl;
});

final remainingMlProvider = Provider<int>((ref) {
  final hydration = ref.watch(hydrationProvider);
  final user = ref.watch(userProvider);
  return hydration.remaining(user.dailyGoalMl);
});

final weeklyHistoryProvider = FutureProvider<Map<String, int>>((ref) async {
  final todayTotal = ref.watch(todayTotalMlProvider);
  final userId = Supabase.instance.client.auth.currentUser?.id;

  if (userId == null) return _localWeeklyHistory(todayTotal, null);

  try {
    final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
    final todayStart = DateTime(
        DateTime.now().year, DateTime.now().month, DateTime.now().day);

    final response = await Supabase.instance.client
        .from('water_logs')
        .select('amount_ml, logged_at')
        .eq('user_id', userId)
        .gte('logged_at', sevenDaysAgo.toIso8601String())
        .lt('logged_at', todayStart.toIso8601String());

    final result = <String, int>{};

    // Son 6 gün (dün dahil) + bugün = 7 gün
    for (int i = 1; i <= 6; i++) {
      final date = DateTime.now().subtract(Duration(days: i));
      result[_fmt(date)] = 0;
    }

    for (final row in response as List) {
      final loggedAt =
      DateTime.parse(row['logged_at'] as String).toLocal();
      final key = _fmt(loggedAt);
      if (result.containsKey(key)) {
        result[key] = (result[key] ?? 0) + (row['amount_ml'] as int);
      }
    }

    // Bugünü en sona ekle
    result[_fmt(DateTime.now())] = todayTotal;

    return result;
  } catch (e) {
    debugPrint('Supabase history hatası: $e');
    return _localWeeklyHistory(todayTotal, userId);
  }
});


String _fmt(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

Future<Map<String, int>> _localWeeklyHistory(
    int todayTotal, String? uid) async {
  final prefs = await SharedPreferences.getInstance();
  final key = uid != null ? '${_historyKey}_$uid' : _historyKey;
  final historyStr = prefs.getString(key);
  final raw = historyStr != null
      ? jsonDecode(historyStr) as Map<String, dynamic>
      : <String, dynamic>{};

  final result = <String, int>{};
  for (int i = 1; i <= 6; i++) {
    final date = DateTime.now().subtract(Duration(days: i));
    result[_fmt(date)] = (raw[_fmt(date)] as int?) ?? 0;
  }

  // Bugünü en sona ekle
  result[_fmt(DateTime.now())] = todayTotal;
  return result;
}