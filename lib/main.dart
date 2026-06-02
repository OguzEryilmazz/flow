import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/fcm_service.dart'; // ← EKLE
import 'core/notification_service.dart';
import 'core/theme.dart';
import 'core/theme_provider.dart';
import 'core/language_provider.dart';
import 'core/app_strings.dart';
import 'data/services/storage_service.dart';
import 'features/splash/splash_screen.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await Supabase.initialize(
    url: 'https://midgdesnggqkiyfpvmgc.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im1pZGdkZXNuZ2dxa2l5ZnB2bWdjIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Nzc1NjEwOTksImV4cCI6MjA5MzEzNzA5OX0.E4s_pxO8sQdjFpoRiZuThrYZFKK-GvMqaxmGWrDiLHY',
    authOptions: const FlutterAuthClientOptions(
      authFlowType: AuthFlowType.pkce,
    ),
  );

  // ── Auth state değişince FCM token kaydet ──────────────────────────────
  Supabase.instance.client.auth.onAuthStateChange.listen((data) {
    if (data.event == AuthChangeEvent.signedIn) {
      FCMService.init();
    }
  });

  await StorageService.init();
  await NotificationService.init();

  final prefs = await SharedPreferences.getInstance();
  final lang = prefs.getString('app_language') ?? 'tr';
  AppStrings.setLanguage(lang);

  runApp(const ProviderScope(child: FlowApp()));
}

class FlowApp extends ConsumerStatefulWidget {
  const FlowApp({super.key});

  @override
  ConsumerState<FlowApp> createState() => _FlowAppState();
}

class _FlowAppState extends ConsumerState<FlowApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prefs = await SharedPreferences.getInstance();
      final lang = prefs.getString('app_language') ?? 'tr';
      ref.read(languageProvider.notifier).setLanguage(lang);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ref.watch(themeProvider);
    ref.watch(languageProvider);

    return MaterialApp(
      title: 'FLOW',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      home: const SplashScreen(),
    );
  }
}