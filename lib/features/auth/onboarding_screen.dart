import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:animate_do/animate_do.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants.dart';
import '../../core/fcm_service.dart';
import '../../core/notification_service.dart';
import '../../core/theme.dart';
import '../../core/app_strings.dart';
import '../../core/language_provider.dart';
import '../../data/models/user_model.dart';
import '../../core/profile_service.dart';
import '../../shared/widgets/planet_painter.dart';
import '../aqua/weather_provider.dart';
import 'user_provider.dart';
import '../hydration/hydration_provider.dart';
import '../hydration/home_screen.dart';
import '../../core/planet_theme.dart';
import '../planet/animated_planet.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with TickerProviderStateMixin {
  // ── Sayfa ─────────────────────────────────────────────────────────────────
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool? _isLoginFlow; // null | false=signup | true=login
  PlanetType _selectedPlanet = PlanetType.earth;

  int get _totalPages => 7;

  List<double> get _pageTargets => [0.05, 0.48, 0.65, 0.72, 0.84, 0.90, 0.95];

  // ── Planet animasyonları ──────────────────────────────────────────────────
  late final AnimationController _planetCtrl;
  late final AnimationController _waveCtrl;
  late final AnimationController _shakeCtrl;
  late Animation<double> _planetProgress;
  late Animation<double> _crackFade;
  late Animation<double> _cloudFade;
  late Animation<double> _glowFade;
  late Animation<double> _shakeAnim;
  double _fromProgress = 0.05;

  // ── Dil ───────────────────────────────────────────────────────────────────
  String? _selectedLang;

  // ── Auth ──────────────────────────────────────────────────────────────────
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureLoginPassword = true;

  // ── İsim (signup) ─────────────────────────────────────────────────────────
  final _nameCtrl = TextEditingController();
  final _nameFocusNode = FocusNode();
  bool _nameHasError = false;

  // ── Hedef & Bildirim (signup) ─────────────────────────────────────────────
  double _goalMl = AppConstants.defaultDailyGoal.toDouble();
  bool _morning = true;
  bool _noon = true;
  bool _evening = true;

  // ── Genel ─────────────────────────────────────────────────────────────────
  bool _isLoading = false;

  // ── initState ─────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();

    _planetCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _shakeAnim = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _shakeCtrl, curve: Curves.elasticIn));

    _rebuildPlanetAnimations(0);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      setState(() => _selectedLang = ref.read(languageProvider));
    });
  }

  // ── Planet yardımcıları ───────────────────────────────────────────────────
  void _rebuildPlanetAnimations(int toPage) {
    final targets = _pageTargets;
    final safeTo = toPage.clamp(0, targets.length - 1);
    final safeFrom = _currentPage.clamp(0, targets.length - 1);

    _planetProgress = Tween<double>(
      begin: _fromProgress,
      end: targets[safeTo],
    ).animate(CurvedAnimation(parent: _planetCtrl, curve: Curves.easeInOut));

    // Çatlak: sadece sayfa 0'da görünür
    final crackTo = toPage == 0 ? 1.0 : 0.0;
    final crackFrom = safeFrom == 0 ? 1.0 : 0.0;
    _crackFade = Tween<double>(
      begin: crackFrom,
      end: crackTo,
    ).animate(CurvedAnimation(parent: _planetCtrl, curve: Curves.easeIn));

    // Bulut: signup sayfa 3-4
    double cloudTo, cloudFrom;
    if (_isLoginFlow == true) {
      cloudTo = cloudFrom = 0.0;
    } else {
      cloudTo = toPage >= 3 ? (toPage == 4 ? 1.0 : 0.5) : 0.0;
      cloudFrom = safeFrom >= 3 ? (safeFrom == 4 ? 1.0 : 0.5) : 0.0;
    }
    _cloudFade = Tween<double>(
      begin: cloudFrom,
      end: cloudTo,
    ).animate(CurvedAnimation(parent: _planetCtrl, curve: Curves.easeOut));

    // Parıltı: sadece signup son sayfa
    final glowTo = (_isLoginFlow != true && toPage == 4) ? 1.0 : 0.0;
    final glowFrom = (_isLoginFlow != true && safeFrom == 4) ? 1.0 : 0.0;
    _glowFade = Tween<double>(
      begin: glowFrom,
      end: glowTo,
    ).animate(CurvedAnimation(parent: _planetCtrl, curve: Curves.easeOut));
  }

  void _animateToPlanetState(int toPage) {
    _planetCtrl.reset();
    _rebuildPlanetAnimations(toPage);
    _planetCtrl.forward().then((_) {
      _fromProgress = _pageTargets[toPage.clamp(0, _pageTargets.length - 1)];
    });
  }

  // ── Shake ─────────────────────────────────────────────────────────────────
  void _triggerShake() {
    setState(() => _nameHasError = true);
    _shakeCtrl.forward(from: 0).then((_) {
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) setState(() => _nameHasError = false);
      });
    });
  }

  // ── dispose ───────────────────────────────────────────────────────────────
  @override
  void dispose() {
    _pageController.dispose();
    _planetCtrl.dispose();
    _waveCtrl.dispose();
    _shakeCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    _nameFocusNode.dispose();
    super.dispose();
  }

  // ── Yardımcılar ───────────────────────────────────────────────────────────
  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppTheme.waterBlueDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _dismissKeyboard() => FocusScope.of(context).unfocus();

  void _goNext() => _pageController.nextPage(
    duration: const Duration(milliseconds: 420),
    curve: Curves.easeInOut,
  );

  void _navigateHome() {
    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const HomeScreen(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 500),
      ),
      (r) => false,
    );
  }

  // ── Geri ─────────────────────────────────────────────────────────────────
  void _prevPage() {
    if (_currentPage == 0) return;
    _dismissKeyboard();
    _pageController.previousPage(
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeInOut,
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // _nextPage — akışın kalbi
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> _nextPage() async {
    _dismissKeyboard();

    // ── Sayfa 0: Dil ────────────────────────────────────────────────────────
    if (_currentPage == 0) {
      if (_selectedLang == null) {
        _showSnack(
          AppStrings.isTurkish
              ? 'Lütfen bir dil seç'
              : 'Please select a language',
        );
        return;
      }
      ref.read(languageProvider.notifier).setLanguage(_selectedLang!);
      _goNext();
      return;
    }

    // ── Sayfa 1: Auth ────────────────────────────────────────────────────────
    if (_currentPage == 1) {
      // Tek akış: önce email/şifre ile signup dene,
      // hesap varsa login'e düş
      final session = Supabase.instance.client.auth.currentSession;
      if (session != null) {
        _goNext();
        return;
      }
      if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(_emailCtrl.text.trim())) {
        _showSnack(
          AppStrings.isTurkish
              ? 'Geçerli bir email gir'
              : 'Enter a valid email',
        );
        return;
      }
      if (_passwordCtrl.text.length < 6) {
        _showSnack(
          AppStrings.isTurkish
              ? 'Şifre en az 6 karakter'
              : 'Password min 6 chars',
        );
        return;
      }

      // Mevcut kullanıcı mı kontrol et → signup dene, hata gelirse login
      setState(() => _isLoading = true);
      try {
        final res = await Supabase.instance.client.auth.signUp(
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text,
        );
        setState(() => _isLoading = false);
        if (res.user != null) {
          _goNext(); // Yeni kayıt → İsim sayfasına
        }
      } on AuthException catch (e) {
        setState(() => _isLoading = false);
        if (_isAccountExistsError(e)) {
          // Hesap var → sessizce login yap, Home'a git
          await _loginSilent();
        } else {
          _showSnack('${e.message}');
        }
      } catch (e) {
        setState(() => _isLoading = false);
        _showSnack('$e');
      }
      return;
    }

    // ── Sayfa 2: İsim ────────────────────────────────────────────────────────
    if (_currentPage == 2) {
      if (_nameCtrl.text.trim().isEmpty) {
        _triggerShake();
        return;
      }
      _goNext();
      return;
    }

    // ── Sayfa 3: Hedef → bildirim izni iste ─────────────────────────────────
    if (_currentPage == 3) {
      _goNext();
      return;
    }
    if (_currentPage == 4) {
      _goNext();
      return;
    }
    if (_currentPage == 5) {
      await NotificationService.requestPermission();
      ref.read(weatherProvider.notifier).fetchWeather();
      _goNext();
      return;
    }
    if (_currentPage == 6) {
      await _finish();
      return;
    }
  }

  Future<void> _loginSilent() async {
    setState(() => _isLoading = true);
    try {
      await Supabase.instance.client.auth.signInWithPassword(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
      );
      final uid = Supabase.instance.client.auth.currentUser!.id;
      final profile = await ProfileService().getProfile(uid);
      if (profile != null) {
        final user = UserModel(
          name: profile['name'] as String? ?? '',
          username: profile['username'] as String? ?? '',
          dailyGoalMl: profile['daily_goal_ml'] as int? ?? 2000,
          planetType: profile['planet_type'] as String? ?? 'earth',
          reminderMorning: true,
          reminderNoon: true,
          reminderEvening: true,
          onboardingDone: true,
        );
        await ref.read(userProvider.notifier).updateUser(user);
        await ref.read(userProvider.notifier).completeOnboarding();
      }
      if (!mounted) return;
      await ref.read(hydrationProvider.notifier).reloadForUser();
      await FCMService.init();
      _navigateHome();
    } on AuthException catch (e) {
      setState(() => _isLoading = false);
      _showSnack(
        AppStrings.isTurkish
            ? 'Şifre yanlış. Tekrar dene.'
            : 'Wrong password. Try again.',
      );
    } catch (e) {
      setState(() => _isLoading = false);
      _showSnack('$e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // _finish — signup'ı tamamla (email veya Google)
  // username: ProfileService._generateUniqueUsername(name) otomatik üretir
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> _finish() async {
    setState(() => _isLoading = true);
    try {
      final name = _nameCtrl.text.trim();
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) {
        _showSnack(
          AppStrings.isTurkish ? 'Oturum bulunamadı' : 'No session found',
        );
        return;
      }

      final uid = session.user.id;
      var profile = await ProfileService().getProfile(uid);

      if (profile == null) {
        await ProfileService().createProfile(
          userId: uid,
          email: session.user.email ?? '',
          name: name.isNotEmpty
              ? name
              : session.user.userMetadata?['name'] ?? 'User',
          dailyGoalMl: _goalMl.round(),
          planetType: _selectedPlanet.key,
        );
        profile = await ProfileService().getProfile(uid);
      } else {
        await ProfileService().updateGoal(uid, _goalMl.round());
      }

      await _saveUserAndNavigate(profile, name);
    } catch (e) {
      _showSnack('$e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Profili UserModel'e çevir → state'e kaydet → Home
  Future<void> _saveUserAndNavigate(
    Map<String, dynamic>? profile,
    String fallbackName,
  ) async {
    final user = UserModel(
      name: profile?['name'] as String? ?? fallbackName,
      username: profile?['username'] as String? ?? '',
      dailyGoalMl: _goalMl.round(),
      reminderMorning: _morning,
      reminderNoon: _noon,
      reminderEvening: _evening,
      onboardingDone: true,
      planetType: profile!['planet_type'] as String? ?? 'earth',
    );
    await ref.read(userProvider.notifier).updateUser(user);
    await ref.read(userProvider.notifier).completeOnboarding();
    if (!mounted) return;
    await ref.read(hydrationProvider.notifier).reloadForUser();
    await FCMService.init();
    _navigateHome();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // _signInWithGoogle
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);
    try {
      const webClientId =
          '597664235455-kfo4nt4kvf21bh8dpdo1ha1j4casbp7l.apps.googleusercontent.com';
      final gs = GoogleSignIn(serverClientId: webClientId);
      try {
        await gs.signOut();
        await gs.disconnect();
      } catch (_) {}

      final gUser = await gs.signIn();
      if (gUser == null) {
        setState(() => _isLoading = false);
        return;
      }

      final gAuth = await gUser.authentication;
      if (gAuth.accessToken == null || gAuth.idToken == null) {
        _showSnack(
          AppStrings.isTurkish
              ? 'Google token alınamadı'
              : 'Could not get Google token',
        );
        return;
      }

      final res = await Supabase.instance.client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: gAuth.idToken!,
        accessToken: gAuth.accessToken!,
      );
      if (res.user == null) {
        _showSnack(AppStrings.isTurkish ? 'Giriş başarısız' : 'Sign in failed');
        return;
      }

      final uid = res.user!.id;
      final profile = await ProfileService().getProfile(uid);

      if (profile != null) {
        // Mevcut Google kullanıcısı → direkt Home
        final user = UserModel(
          name: profile['name'] as String? ?? gUser.displayName ?? 'User',
          username: profile['username'] as String? ?? '',
          dailyGoalMl: profile['daily_goal_ml'] as int? ?? 2000,
          planetType: profile['planet_type'] as String? ?? 'earth',
          reminderMorning: true,
          reminderNoon: true,
          reminderEvening: true,
          onboardingDone: true,
        );
        await ref.read(userProvider.notifier).updateUser(user);
        await ref.read(userProvider.notifier).completeOnboarding();
        if (!mounted) return;
        await ref.read(hydrationProvider.notifier).reloadForUser();
        _navigateHome();
      } else {
        // Yeni Google kullanıcısı → isim sayfasına ismi doldur, devam et
        // profil + username _finish()'te oluşturulacak
        _nameCtrl.text = gUser.displayName ?? '';
        setState(() => _isLoginFlow = false);
        if (!mounted) return;
        _goNext(); // Auth(1) → İsim(2)
      }
    } catch (e) {
      _showSnack('Google: $e');
      debugPrint('GOOGLE ERROR: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Dialog & hata yardımcıları ────────────────────────────────────────────
  Future<void> _showAuthDialog({
    required String title,
    required String body,
    required String actionLabel,
    required VoidCallback onAction,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        content: Text(body, style: const TextStyle(fontSize: 14, height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              AppStrings.isTurkish ? 'İptal' : 'Cancel',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              onAction();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.waterBlue,
              minimumSize: Size.zero,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              actionLabel,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _isAccountExistsError(AuthException e) {
    final msg = e.message.toLowerCase();
    return msg.contains('already registered') ||
        msg.contains('user already exists') ||
        msg.contains('email already') ||
        e.statusCode == '422';
  }

  bool _isInvalidCredentialsError(AuthException e) {
    final msg = e.message.toLowerCase();
    return msg.contains('invalid login credentials') ||
        msg.contains('invalid credentials') ||
        msg.contains('user not found') ||
        msg.contains('email not confirmed') ||
        e.statusCode == '400';
  }

  // ─────────────────────────────────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    ref.watch(languageProvider);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final isLastPage = _currentPage == _totalPages - 1;
    final btnLabel = isLastPage
        ? AppStrings.createPlanet
        : AppStrings.continueBtn;

    return Scaffold(
      backgroundColor: cs.surface,
      body: SafeArea(
        child: Column(
          children: [
            _buildPlanetHeader(cs),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_totalPages, (i) => _buildDot(i, cs)),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (i) {
                  _animateToPlanetState(i);
                  setState(() => _currentPage = i);
                },
                children: _buildPages(cs, tt),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Row(
                children: [
                  if (_currentPage > 0) ...[
                    SizedBox(
                      height: 52,
                      width: 52,
                      child: OutlinedButton(
                        onPressed: _isLoading ? null : _prevPage,
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: cs.onSurface.withOpacity(0.2),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding: EdgeInsets.zero,
                        ),
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 18,
                          color: cs.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _nextPage,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.waterBlue,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: 0,
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                btnLabel,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Sayfa listesi — akışa göre dinamik ───────────────────────────────────
  List<Widget> _buildPages(ColorScheme cs, TextTheme tt) {
    return [
      _buildPageLang(cs, tt),
      _buildPageAuth(cs, tt, startOnLogin: false),
      _buildPageName(cs, tt),
      _buildPagePlanet(cs, tt),
      _buildPageGoal(cs, tt),
      _buildPagePermissions(cs, tt),
      _buildPageReminders(cs, tt),
    ];
  }

  // ─────────────────────────────────────────────────────────────────────────
  // PLANET HEADER & DOT
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildPlanetHeader(ColorScheme cs) {
    return AnimatedBuilder(
      animation: Listenable.merge([_planetCtrl, _waveCtrl]),
      builder: (_, __) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 4),
        child: SizedBox(
          width: 130,
          height: 130,
          child: CustomPaint(
            painter: PlanetPainter(
              progress: _planetProgress.value,
              wavePhase: _waveCtrl.value * math.pi * 2,
              crackOpacity: _crackFade.value,
              cloudOpacity: _cloudFade.value,
              glowOpacity: _glowFade.value,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDot(int index, ColorScheme cs) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(horizontal: 4),
      width: _currentPage == index ? 24 : 8,
      height: 8,
      decoration: BoxDecoration(
        color: _currentPage == index
            ? AppTheme.waterBlue
            : cs.onSurface.withOpacity(0.15),
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // SAYFA 0: Dil
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildPageLang(ColorScheme cs, TextTheme tt) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          const SizedBox(height: 8),
          FadeInUp(
            delay: const Duration(milliseconds: 100),
            child: Text(
              '🌐 Dil / Language',
              style: tt.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 20),
          FadeInUp(
            delay: const Duration(milliseconds: 200),
            child: _langCard('tr', '🇹🇷', 'Türkçe', cs, tt),
          ),
          const SizedBox(height: 10),
          FadeInUp(
            delay: const Duration(milliseconds: 300),
            child: _langCard('en', '🇬🇧', 'English', cs, tt),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _langCard(
    String code,
    String flag,
    String label,
    ColorScheme cs,
    TextTheme tt,
  ) {
    final sel = _selectedLang == code;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedLang = code);
        AppStrings.setLanguage(code);
        setState(() {});
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: sel ? AppTheme.waterBlue.withOpacity(0.10) : cs.surfaceVariant,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: sel ? AppTheme.waterBlue : cs.outline,
            width: sel ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Text(flag, style: const TextStyle(fontSize: 26)),
            const SizedBox(width: 14),
            Text(
              label,
              style: tt.bodyLarge?.copyWith(
                fontWeight: sel ? FontWeight.w600 : FontWeight.w400,
                color: sel ? AppTheme.waterBlueDark : cs.onSurface,
              ),
            ),
            const Spacer(),
            if (sel)
              const Icon(
                Icons.check_circle,
                color: AppTheme.waterBlue,
                size: 22,
              ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // SAYFA 1: Auth
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildPageAuth(
    ColorScheme cs,
    TextTheme tt, {
    required bool startOnLogin,
  }) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          const SizedBox(height: 4),
          FadeInDown(
            child: Text(
              AppStrings.isTurkish
                  ? 'FLOW\'a Hoş Geldin 🌊'
                  : 'Welcome to FLOW 🌊',
              style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: cs.onSurface),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 4),
          FadeInDown(
            delay: const Duration(milliseconds: 100),
            child: Text(
              AppStrings.isTurkish
                  ? 'E-posta ve şifrenle devam et'
                  : 'Continue with your email and password',
              style: tt.bodySmall?.copyWith(
                color: cs.onSurface.withOpacity(0.5),
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 20),
          FadeInUp(
            delay: const Duration(milliseconds: 150),
            child: _input(
              _emailCtrl,
              AppStrings.isTurkish ? 'E-posta' : 'Email',
              Icons.mail_outline,
              cs,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
            ),
          ),
          const SizedBox(height: 10),
          FadeInUp(
            delay: const Duration(milliseconds: 200),
            child: _input(
              _passwordCtrl,
              AppStrings.isTurkish
                  ? 'Şifre (en az 6 karakter)'
                  : 'Password (min 6 chars)',
              Icons.lock_outline,
              cs,
              obscure: _obscurePassword,
              suffix: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                  color: cs.onSurface.withOpacity(0.4),
                  size: 20,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
          ),
          const SizedBox(height: 16),
          FadeInUp(
            delay: const Duration(milliseconds: 250),
            child: _dividerOr(cs),
          ),
          const SizedBox(height: 12),
          FadeInUp(
            delay: const Duration(milliseconds: 300),
            child: _GoogleBtn(
              onPressed: _isLoading ? null : _signInWithGoogle,
              cs: cs,
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _dividerOr(ColorScheme cs) {
    return Row(
      children: [
        Expanded(child: Divider(color: cs.onSurface.withOpacity(0.15))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            AppStrings.isTurkish ? 'veya' : 'or',
            style: TextStyle(
              color: cs.onSurface.withOpacity(0.4),
              fontSize: 13,
            ),
          ),
        ),
        Expanded(child: Divider(color: cs.onSurface.withOpacity(0.15))),
      ],
    );
  }

  Widget _input(
    TextEditingController ctrl,
    String hint,
    IconData icon,
    ColorScheme cs, {
    bool obscure = false,
    Widget? suffix,
    TextInputType keyboardType = TextInputType.text,
    bool autocorrect = true,
    TextCapitalization capitalization = TextCapitalization.none,
  }) {
    return TextField(
      controller: ctrl,
      obscureText: obscure,
      keyboardType: keyboardType,
      autocorrect: autocorrect,
      textCapitalization: capitalization,
      style: TextStyle(color: cs.onSurface),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: cs.onSurface.withOpacity(0.4)),
        prefixIcon: Icon(icon, color: cs.onSurface.withOpacity(0.4), size: 20),
        suffixIcon: suffix,
        filled: true,
        fillColor: cs.surfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppTheme.waterBlue.withOpacity(0.5)),
        ),
        contentPadding: const EdgeInsets.all(14),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // SAYFA 2: İsim (sadece signup)
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildPageName(ColorScheme cs, TextTheme tt) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 12),
          FadeInUp(
            delay: const Duration(milliseconds: 100),
            child: Text(
              AppStrings.isTurkish ? 'Merhaba! 👋' : 'Hello there! 👋',
              style: tt.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 8),
          FadeInUp(
            delay: const Duration(milliseconds: 200),
            child: Text(
              AppStrings.isTurkish
                  ? 'Gezegenin seni bekliyor.\nSana nasıl seslenelim?'
                  : 'Your planet is waiting.\nWhat should we call you?',
              style: tt.bodyMedium?.copyWith(
                color: cs.onSurface.withOpacity(0.5),
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 6),
          FadeInUp(
            delay: const Duration(milliseconds: 260),
            child: Text(
              AppStrings.isTurkish
                  ? '✨ Kullanıcı adın isminizden otomatik oluşturulacak'
                  : '✨ Your username will be generated from your name',
              style: tt.bodySmall?.copyWith(
                color: cs.onSurface.withOpacity(0.38),
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 28),
          FadeInUp(
            delay: const Duration(milliseconds: 300),
            child: AnimatedBuilder(
              animation: _shakeAnim,
              builder: (context, child) {
                final offset = _nameHasError
                    ? math.sin(_shakeAnim.value * math.pi * 5) * 10
                    : 0.0;
                return Transform.translate(
                  offset: Offset(offset, 0),
                  child: child,
                );
              },
              child: TextField(
                controller: _nameCtrl,
                focusNode: _nameFocusNode,
                textCapitalization: TextCapitalization.words,
                textAlign: TextAlign.center,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _dismissKeyboard(),
                style: tt.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: cs.onSurface,
                ),
                decoration: InputDecoration(
                  hintText: AppStrings.isTurkish ? 'Adın...' : 'Your name...',
                  hintStyle: TextStyle(
                    color: cs.onSurface.withOpacity(0.3),
                    fontWeight: FontWeight.w400,
                  ),
                  filled: true,
                  fillColor: cs.surfaceVariant,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: _nameHasError
                          ? Colors.redAccent
                          : AppTheme.waterBlue.withOpacity(0.5),
                      width: _nameHasError ? 2 : 1.5,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: _nameHasError
                          ? Colors.redAccent
                          : Colors.transparent,
                      width: _nameHasError ? 2 : 0,
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 18,
                  ),
                ),
                onChanged: (_) {
                  if (_nameHasError) setState(() => _nameHasError = false);
                },
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // SAYFA 3: Günlük hedef
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildPageGoal(ColorScheme cs, TextTheme tt) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          const SizedBox(height: 8),
          FadeInUp(
            child: Text(
              AppStrings.dailyGoalTitle,
              style: tt.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 6),
          FadeInUp(
            delay: const Duration(milliseconds: 150),
            child: Text(
              '${_goalMl.round()} ml',
              style: tt.displayMedium?.copyWith(
                color: AppTheme.waterBlue,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 10),
          FadeInUp(
            delay: const Duration(milliseconds: 250),
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: AppTheme.waterBlue,
                inactiveTrackColor: cs.onSurface.withOpacity(0.1),
                thumbColor: AppTheme.waterBlueDark,
                overlayColor: AppTheme.waterBlue.withOpacity(0.2),
              ),
              child: Slider(
                value: _goalMl,
                min: AppConstants.minDailyGoal.toDouble(),
                max: AppConstants.maxDailyGoal.toDouble(),
                divisions: 25,
                onChanged: (v) => setState(() => _goalMl = v),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${AppConstants.minDailyGoal} ml',
                style: tt.bodySmall?.copyWith(
                  color: cs.onSurface.withOpacity(0.4),
                ),
              ),
              Text(
                '${AppConstants.maxDailyGoal} ml',
                style: tt.bodySmall?.copyWith(
                  color: cs.onSurface.withOpacity(0.4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // SAYFA 4: Hatırlatıcılar
  // ─────────────────────────────────────────────────────────────────────────

  Widget _buildPagePermissions(ColorScheme cs, TextTheme tt) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          const SizedBox(height: 8),
          FadeInUp(
            child: Text(
              AppStrings.permissionsTitle,
              style: tt.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 6),
          FadeInUp(
            delay: const Duration(milliseconds: 100),
            child: Text(
              AppStrings.permissionsSubtitle,
              style: tt.bodyMedium?.copyWith(
                color: cs.onSurface.withOpacity(0.5),
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 24),
          FadeInUp(
            delay: const Duration(milliseconds: 200),
            child: _permCard(
              title: AppStrings.permNotifTitle,
              desc: AppStrings.permNotifDesc,
              cs: cs,
              tt: tt,
            ),
          ),
          const SizedBox(height: 14),
          FadeInUp(
            delay: const Duration(milliseconds: 300),
            child: _permCard(
              title: AppStrings.permLocTitle,
              desc: AppStrings.permLocDesc,
              note: AppStrings.permLocNote,
              cs: cs,
              tt: tt,
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _permCard({
    required String title,
    required String desc,
    String? note,
    required ColorScheme cs,
    required TextTheme tt,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.waterBlue.withOpacity(0.07),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.waterBlue.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: tt.bodyLarge?.copyWith(fontWeight: FontWeight.w700, color: cs.onSurface),
          ),
          const SizedBox(height: 6),
          Text(
            desc,
            style: tt.bodyMedium?.copyWith(
              color: cs.onSurface.withOpacity(0.6),
              height: 1.5,
            ),
          ),
          if (note != null) ...[
            const SizedBox(height: 8),
            Text(
              note,
              style: tt.bodySmall?.copyWith(
                color: cs.onSurface.withOpacity(0.4),
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPageReminders(ColorScheme cs, TextTheme tt) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          const SizedBox(height: 8),
          FadeInUp(
            child: Text(
              AppStrings.remindersTitle,
              style: tt.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 4),
          FadeInUp(
            delay: const Duration(milliseconds: 150),
            child: Text(
              AppStrings.remindersSubtitle,
              style: tt.bodyMedium?.copyWith(
                color: cs.onSurface.withOpacity(0.5),
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 16),
          FadeInUp(
            delay: const Duration(milliseconds: 200),
            child: _reminderTile(
              AppStrings.morning,
              '09:00',
              _morning,
              (v) => setState(() => _morning = v),
              cs,
              tt,
            ),
          ),
          FadeInUp(
            delay: const Duration(milliseconds: 300),
            child: _reminderTile(
              AppStrings.noon,
              '13:00',
              _noon,
              (v) => setState(() => _noon = v),
              cs,
              tt,
            ),
          ),
          FadeInUp(
            delay: const Duration(milliseconds: 400),
            child: _reminderTile(
              AppStrings.evening,
              '20:00',
              _evening,
              (v) => setState(() => _evening = v),
              cs,
              tt,
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildPagePlanet(ColorScheme cs, TextTheme tt) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          const SizedBox(height: 8),
          FadeInUp(
            child: Text(
              AppStrings.isTurkish
                  ? 'Gezegenini Seç 🌌'
                  : 'Choose Your Planet 🌌',
              style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700 ,color: cs.onSurface),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 6),
          FadeInUp(
            delay: const Duration(milliseconds: 100),
            child: Text(
              AppStrings.isTurkish
                  ? 'Her gezegen farklı bir dünya.\nHangisi senin?'
                  : 'Each planet is a different world.\nWhich one is yours?',
              style: tt.bodyMedium?.copyWith(
                color: cs.onSurface.withOpacity(0.50),
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 20),
          ...PlanetType.values.asMap().entries.map((entry) {
            final idx = entry.key;
            final type = entry.value;
            final palette = PlanetPalette.of(type);
            final isSel = _selectedPlanet == type;

            return FadeInUp(
              delay: Duration(milliseconds: 120 + idx * 90),
              child: GestureDetector(
                onTap: () => setState(() => _selectedPlanet = type),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOut,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: isSel
                        ? palette.accent.withOpacity(0.10)
                        : cs.surfaceVariant,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isSel ? palette.accent : cs.outline,
                      width: isSel ? 2.0 : 1.0,
                    ),
                    boxShadow: isSel
                        ? [
                            BoxShadow(
                              color: palette.accent.withOpacity(0.18),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : [],
                  ),
                  child: Row(
                    children: [
                      // Canlı mini gezegen (dalgalı animasyonlu)
                      SizedBox(
                        width: 60,
                        height: 60,
                        child: AnimatedPlanet(
                          progress: isSel ? 0.72 : 0.48,
                          size: 60,
                          planetType: type,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${type.emoji}  ${type.label(AppStrings.isTurkish)}',
                              style: tt.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: isSel ? palette.accent : cs.onSurface,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              type.desc(AppStrings.isTurkish),
                              style: tt.bodySmall?.copyWith(
                                color: cs.onSurface.withOpacity(0.45),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: isSel
                            ? Icon(
                                Icons.check_circle_rounded,
                                key: const ValueKey(true),
                                color: palette.accent,
                                size: 24,
                              )
                            : Icon(
                                Icons.radio_button_unchecked_rounded,
                                key: const ValueKey(false),
                                color: cs.onSurface.withOpacity(0.18),
                                size: 24,
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _reminderTile(
    String title,
    String time,
    bool value,
    ValueChanged<bool> onChanged,
    ColorScheme cs,
    TextTheme tt,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: value ? AppTheme.waterBlue.withOpacity(0.10) : cs.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: value ? AppTheme.waterBlue : cs.outline),
      ),
      child: Row(
        children: [
          Text(title, style: tt.bodyLarge?.copyWith(color: cs.onSurface)),
          const Spacer(),
          Text(
            time,
            style: tt.bodySmall?.copyWith(color: cs.onSurface.withOpacity(0.5)),
          ),
          const SizedBox(width: 8),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppTheme.waterBlue,
          ),
        ],
      ),
    );
  }
}

// ─── Google butonu ────────────────────────────────────────────────────────────

class _GoogleBtn extends StatelessWidget {
  final VoidCallback? onPressed;
  final ColorScheme cs;

  const _GoogleBtn({required this.onPressed, required this.cs});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: cs.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            _GoogleLogo(size: 20),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                AppStrings.isTurkish
                    ? 'Google ile devam et'
                    : 'Continue with Google',
                style: TextStyle(
                  color: cs.onSurface,
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoogleLogo extends StatelessWidget {
  final double size;

  const _GoogleLogo({required this.size});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size, size), painter: _GLogoPainter());
}

class _GLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2, cy = size.height / 2, r = size.width / 2;
    canvas.drawCircle(Offset(cx, cy), r, Paint()..color = Colors.white);
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: r * 0.75);
    const colors = [
      Color(0xFF4285F4),
      Color(0xFF34A853),
      Color(0xFFFBBC05),
      Color(0xFFEA4335),
    ];
    for (int i = 0; i < 4; i++) {
      canvas.drawArc(
        rect,
        i * math.pi / 2,
        math.pi / 2,
        true,
        Paint()..color = colors[i],
      );
    }
    canvas.drawCircle(Offset(cx, cy), r * 0.4, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_GLogoPainter _) => false;
}
