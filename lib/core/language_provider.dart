import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_strings.dart';

class LanguageNotifier extends StateNotifier<String> {
  LanguageNotifier() : super('tr') {
    _load();
  }

  static const _key = 'app_language';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final lang = prefs.getString(_key) ?? 'tr';
    state = lang;
    AppStrings.setLanguage(lang);
  }

  Future<void> setLanguage(String langCode) async {
    state = langCode;
    AppStrings.setLanguage(langCode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, langCode);
  }
}

final languageProvider =
StateNotifierProvider<LanguageNotifier, String>((ref) {
  return LanguageNotifier();
});