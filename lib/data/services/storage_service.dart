import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../../core/constants.dart';

class StorageService {
  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // USER
  static Future<void> saveUser(UserModel user) async {
    await _prefs?.setString('user', jsonEncode(user.toJson()));
  }

  static UserModel? getUser() {
    final str = _prefs?.getString('user');
    if (str == null) return null;
    return UserModel.fromJson(jsonDecode(str));
  }

  /// Çıkış yapınca kullanıcı verisini ve onboarding flag'ini temizle
  static Future<void> clearUser() async {
    await _prefs?.remove('user');
    await _prefs?.remove(AppConstants.keyOnboardingDone);
  }

  static bool isOnboardingDone() {
    return _prefs?.getBool(AppConstants.keyOnboardingDone) ?? false;
  }

  static Future<void> setOnboardingDone() async {
    await _prefs?.setBool(AppConstants.keyOnboardingDone, true);
  }

  // STREAK
  static int getStreak() {
    return _prefs?.getInt(AppConstants.keyStreak) ?? 0;
  }

  static Future<void> saveStreak(int streak) async {
    await _prefs?.setInt(AppConstants.keyStreak, streak);
  }

  // LAST LOG DATE
  static String? getLastLogDate() {
    return _prefs?.getString(AppConstants.keyLastLogDate);
  }

  static Future<void> saveLastLogDate(String date) async {
    await _prefs?.setString(AppConstants.keyLastLogDate, date);
  }

  // WATER LOGS (günlük)
  static List<Map<String, dynamic>> getTodayLogs() {
    final str = _prefs?.getString(AppConstants.keyWaterLogs);
    if (str == null) return [];
    final list = jsonDecode(str) as List;
    return list.cast<Map<String, dynamic>>();
  }

  static Future<void> saveTodayLogs(
      List<Map<String, dynamic>> logs) async {
    await _prefs?.setString(
        AppConstants.keyWaterLogs, jsonEncode(logs));
  }

  static Future<void> clearTodayLogs() async {
    await _prefs?.remove(AppConstants.keyWaterLogs);
  }
}