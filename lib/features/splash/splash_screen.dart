import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/fcm_service.dart';
import '../../core/theme.dart';
import '../../core/app_strings.dart';
import '../../core/language_provider.dart';
import '../../core/profile_service.dart';
import '../../data/models/user_model.dart';
import '../../data/services/storage_service.dart';
import '../auth/onboarding_screen.dart';
import '../auth/user_provider.dart';
import '../aqua/weather_provider.dart';
import '../hydration/home_screen.dart';
import '../hydration/hydration_provider.dart';
import '../../shared/widgets/planet_painter.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {

  late final AnimationController _lifeCtrl;
  late final Animation<double> _planetProgress;
  late final Animation<double> _crackFade;
  late final Animation<double> _cloudFade;
  late final Animation<double> _glowFade;

  late final AnimationController _waveCtrl;

  late final AnimationController _uiCtrl;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoSlide;
  late final Animation<double> _taglineFade;
  late final Animation<double> _statusFade;

  late final AnimationController _exitCtrl;
  late final Animation<double> _exitFade;

  String _statusText = '';
  bool _hasError = false;
  Widget? _nextScreen;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _startSequence();
  }

  void _setupAnimations() {
    _lifeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _planetProgress = CurvedAnimation(
      parent: _lifeCtrl,
      curve: const Interval(0.0, 1.0, curve: Curves.easeInOut),
    );
    _crackFade = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
          parent: _lifeCtrl,
          curve: const Interval(0.0, 0.45, curve: Curves.easeIn)),
    );
    _cloudFade = CurvedAnimation(
        parent: _lifeCtrl,
        curve: const Interval(0.55, 1.0, curve: Curves.easeOut));
    _glowFade = CurvedAnimation(
        parent: _lifeCtrl,
        curve: const Interval(0.60, 1.0, curve: Curves.easeOut));

    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();

    _uiCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _logoFade = CurvedAnimation(
        parent: _uiCtrl,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOut));
    _logoSlide = Tween<double>(begin: 24.0, end: 0.0).animate(
      CurvedAnimation(
          parent: _uiCtrl,
          curve: const Interval(0.0, 0.55, curve: Curves.easeOut)),
    );
    _taglineFade = CurvedAnimation(
        parent: _uiCtrl,
        curve: const Interval(0.35, 1.0, curve: Curves.easeOut));
    _statusFade = CurvedAnimation(
        parent: _uiCtrl,
        curve: const Interval(0.55, 1.0, curve: Curves.easeOut));

    _exitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _exitFade = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _exitCtrl, curve: Curves.easeIn),
    );
  }

  Future<void> _startSequence() async {
    _lifeCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 300));
    _uiCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 200));
    await _initialize();
  }

  Future<void> _initialize() async {
    try {
      _setStatus(AppStrings.isTurkish ? 'Yükleniyor...' : 'Loading...');

      final session = Supabase.instance.client.auth.currentSession;

      if (session == null) {
        await _lifeCtrl.animateTo(0.25,
            duration: const Duration(milliseconds: 600));
        _setStatus(AppStrings.isTurkish ? 'Hazırlanıyor...' : 'Preparing...');
        await Future.delayed(const Duration(milliseconds: 500));
        _nextScreen = const OnboardingScreen();
        await _playExitAndNavigate();
        return;
      }

      _setStatus(AppStrings.isTurkish
          ? 'Profil yükleniyor...'
          : 'Loading profile...');

      final userId = session.user.id;
      final profile = await ProfileService().getProfile(userId);

      if (profile == null) {
        _nextScreen = const OnboardingScreen();
        await _playExitAndNavigate();
        return;
      }

      _setStatus(AppStrings.isTurkish
          ? 'Veriler hazırlanıyor...'
          : 'Syncing data...');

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
      await StorageService.saveUser(user);

      await ref.read(hydrationProvider.notifier).reloadForUser();

      await FCMService.init();

      // Hava durumunu arka planda başlat — splash bitmesini beklemez,
      // Aqua açıldığında weatherProvider'da hazır olur.
      ref.read(weatherProvider.notifier).fetchWeather(silent: true);

      if (_lifeCtrl.value < 1.0) {
        await _lifeCtrl.animateTo(1.0,
            duration: Duration(
                milliseconds: ((1.0 - _lifeCtrl.value) * 1200).round()));
      }

      _setStatus(AppStrings.isTurkish
          ? 'Gezegeniniz hazır! 🌍'
          : 'Your planet is ready! 🌍');
      await Future.delayed(const Duration(milliseconds: 400));

      _nextScreen = const HomeScreen();
      await _playExitAndNavigate();
    } catch (e) {
      setState(() {
        _hasError = true;
        _statusText = AppStrings.isTurkish
            ? 'Bağlantı hatası, yeniden deneniyor...'
            : 'Connection error, retrying...';
      });
      await Future.delayed(const Duration(seconds: 2));
      try {
        await _initialize();
      } catch (_) {
        _nextScreen = const OnboardingScreen();
        await _playExitAndNavigate();
      }
    }
  }

  Future<void> _playExitAndNavigate() async {
    if (!mounted) return;
    _waveCtrl.stop();
    await _exitCtrl.forward();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => _nextScreen!,
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }

  void _setStatus(String text) {
    if (!mounted) return;
    setState(() {
      _statusText = text;
      _hasError = false;
    });
  }

  @override
  void dispose() {
    _lifeCtrl.dispose();
    _waveCtrl.dispose();
    _uiCtrl.dispose();
    _exitCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(languageProvider);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return AnimatedBuilder(
      animation: Listenable.merge([_lifeCtrl, _waveCtrl, _uiCtrl, _exitCtrl]),
      builder: (context, _) {
        return Scaffold(
          backgroundColor: cs.surface,
          body: FadeTransition(
            opacity: _exitFade,
            child: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 200,
                            height: 200,
                            child: CustomPaint(
                              painter: PlanetPainter(
                                progress: _planetProgress.value * 0.85,
                                wavePhase: _waveCtrl.value * math.pi * 2,
                                crackOpacity: _crackFade.value,
                                cloudOpacity: _cloudFade.value,
                                glowOpacity: _glowFade.value,
                              ),
                            ),
                          ),
                          const SizedBox(height: 36),
                          FadeTransition(
                            opacity: _logoFade,
                            child: AnimatedBuilder(
                              animation: _logoSlide,
                              builder: (_, child) => Transform.translate(
                                offset: Offset(0, _logoSlide.value),
                                child: child,
                              ),
                              child: Text(
                                'FLOW',
                                style: tt.displayLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 44,
                                  letterSpacing: 8,
                                  color: AppTheme.waterBlue,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          FadeTransition(
                            opacity: _taglineFade,
                            child: Text(
                              AppStrings.isTurkish
                                  ? 'Her yudum gezegenini canlandırır'
                                  : 'Every sip brings your planet to life',
                              style: tt.bodyMedium?.copyWith(
                                color: cs.onSurface.withOpacity(0.40),
                                letterSpacing: 0.3,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  FadeTransition(
                    opacity: _statusFade,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(40, 0, 40, 52),
                      child: Column(
                        children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            child: Text(
                              _statusText,
                              key: ValueKey(_statusText),
                              style: tt.bodySmall?.copyWith(
                                color: _hasError
                                    ? Colors.redAccent
                                    : cs.onSurface.withOpacity(0.38),
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _PulsingBar(progress: _lifeCtrl.value),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PulsingBar extends StatefulWidget {
  final double progress;
  const _PulsingBar({required this.progress});

  @override
  State<_PulsingBar> createState() => _PulsingBarState();
}

class _PulsingBarState extends State<_PulsingBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: SizedBox(
          height: 3,
          child: Stack(
            children: [
              Container(color: AppTheme.waterBlue.withOpacity(0.10)),
              FractionallySizedBox(
                widthFactor: (widget.progress * 0.7 +
                    _ctrl.value * 0.18 +
                    0.10)
                    .clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.waterBlue.withOpacity(0.0),
                        AppTheme.waterBlue,
                        AppTheme.waterBlue.withOpacity(0.3),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}