import 'notification_service.dart';

class NotificationManager {
  // Hatırlatıcıları kullanıcı ayarlarına göre kur/kaldır
  static Future<void> scheduleReminders({
    required bool morning,
    required bool noon,
    required bool evening,
    required bool isTurkish,
  }) async {
    final title = isTurkish ? '💧 Su içme vakti!' : '💧 Time to drink water!';

    if (morning) {
      await NotificationService.scheduleDaily(
        id: NotificationService.idMorning,
        title: title,
        body: isTurkish
            ? 'Güne enerjik başla, bir bardak su iç! 🌅'
            : 'Start the day right, drink a glass of water! 🌅',
        hour: 9,
        minute: 0,
      );
    } else {
      await NotificationService.cancel(NotificationService.idMorning);
    }

    if (noon) {
      await NotificationService.scheduleDaily(
        id: NotificationService.idNoon,
        title: title,
        body: isTurkish
            ? 'Öğle molasında su içmeyi unutma! ☀️'
            : "Don't forget to drink water at lunch! ☀️",
        hour: 13,
        minute: 0,
      );
    } else {
      await NotificationService.cancel(NotificationService.idNoon);
    }

    if (evening) {
      await NotificationService.scheduleDaily(
        id: NotificationService.idEvening,
        title: title,
        body: isTurkish
            ? 'Akşam oldu, günlük hedefe ulaştın mı? 🌙'
            : 'Evening check — did you reach your daily goal? 🌙',
        hour: 20,
        minute: 0,
      );
    } else {
      await NotificationService.cancel(NotificationService.idEvening);
    }
  }

  // Az kaldı bildirimi — hydration_provider'dan çağrılacak
  static Future<void> notifyRemaining({
    required int remainingMl,
    required bool isTurkish,
  }) async {
    if (remainingMl <= 0) return;
    await NotificationService.showNow(
      id: NotificationService.idRemaining,
      title: isTurkish ? '💧 Az kaldı!' : '💧 Almost there!',
      body: isTurkish
          ? 'Hedefe ulaşmak için $remainingMl ml daha iç!'
          : 'Drink $remainingMl ml more to reach your goal!',
    );
  }

  // Hedef tamamlandı bildirimi
  static Future<void> notifyGoalCompleted({
    required int streakDays,
    required bool isTurkish,
  }) async {
    final streakText = streakDays > 1
        ? (isTurkish
        ? ' $streakDays günlük serin devam ediyor! 🔥'
        : ' $streakDays day streak! 🔥')
        : '';

  }
}