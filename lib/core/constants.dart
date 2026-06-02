class AppConstants {
  // Padding sistemi
  static const double paddingXS = 8.0;
  static const double paddingS = 16.0;
  static const double paddingM = 24.0;
  static const double paddingL = 32.0;

  // Su miktarları (ml)
  static const int waterSmall = 200;
  static const int waterMedium = 300;
  static const int waterLarge = 500;
  static const int defaultDailyGoal = 2000;
  static const int minDailyGoal = 1500;
  static const int maxDailyGoal = 4000;

  // Gezegen eşikleri (yüzde)
  static const double planetDry = 0.25;
  static const double planetGrowing = 0.50;
  static const double planetLush = 0.75;
  static const double planetThriving = 1.0;

  // Dil
  static const String keyLanguage = 'app_language';

  // Storage keys
  static const String keyDailyGoal = 'daily_goal_ml';
  static const String keyUserName = 'user_name';
  static const String keyStreak = 'streak_days';
  static const String keyLastLogDate = 'last_log_date';
  static const String keyWaterLogs = 'water_logs';
  static const String keyOnboardingDone = 'onboarding_done';
  static const String keyReminderMorning = 'reminder_morning';
  static const String keyReminderNoon = 'reminder_noon';
  static const String keyReminderEvening = 'reminder_evening';
}