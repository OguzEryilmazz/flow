import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme.dart';
import '../../core/theme_provider.dart';
import '../../core/app_strings.dart';
import '../../core/constants.dart';
import '../../core/language_provider.dart';
import '../../core/notification_manager.dart';
import '../../core/notification_service.dart';
import '../auth/user_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late double _goalMl;
  late bool _morning;
  late bool _noon;
  late bool _evening;

  @override
  void initState() {
    super.initState();
    final user = ref.read(userProvider);
    _goalMl = user.dailyGoalMl.toDouble();
    _morning = user.reminderMorning;
    _noon = user.reminderNoon;
    _evening = user.reminderEvening;
  }

  Future<void> _save() async {
    await ref.read(userProvider.notifier).updateUser(
      ref.read(userProvider).copyWith(
        dailyGoalMl: _goalMl.round(),
        reminderMorning: _morning,
        reminderNoon: _noon,
        reminderEvening: _evening,
      ),
    );
    await NotificationManager.scheduleReminders(
      morning: _morning,
      noon: _noon,
      evening: _evening,
      isTurkish: AppStrings.isTurkish,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.savedMsg),
          backgroundColor: AppTheme.planetGreen,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ref.watch(themeProvider);
    ref.watch(languageProvider);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final lang = ref.watch(languageProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.settings, style: theme.textTheme.displayMedium),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          // Test bildirimi butonu — test sonrası kaldır
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => NotificationService.testNotification(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppConstants.paddingS),
        children: [
          // ── Görünüm ──
          _sectionTitle(context, AppStrings.appearanceSection, cs),
          _card(isDark,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(children: [
                    _icon(Icons.dark_mode_rounded,
                        isDark ? AppTheme.waterBlue : AppTheme.textSecondary),
                    const SizedBox(width: 12),
                    Text(AppStrings.darkMode, style: theme.textTheme.bodyLarge),
                  ]),
                  Switch(
                    value: isDark,
                    onChanged: (_) =>
                        ref.read(themeProvider.notifier).toggle(),
                    activeColor: AppTheme.waterBlue,
                  ),
                ],
              )),

          const SizedBox(height: 20),

          // ── Dil ──
          _sectionTitle(context, AppStrings.languageSection, cs),
          _card(isDark,
              child: Row(
                children: [
                  _langOption(context, 'tr', '🇹🇷', AppStrings.turkish, lang),
                  const SizedBox(width: 12),
                  _langOption(context, 'en', '🇬🇧', AppStrings.english, lang),
                ],
              )),

          const SizedBox(height: 20),

          // ── Günlük Hedef ──
          _sectionTitle(context, AppStrings.goalSection, cs),
          _card(isDark,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(AppStrings.goalLabel,
                          style: theme.textTheme.bodyLarge),
                      Text(
                        '${_goalMl.round()} ml',
                        style: const TextStyle(
                          color: AppTheme.waterBlue,
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: AppTheme.waterBlue,
                      inactiveTrackColor: Theme.of(context).dividerColor,
                      thumbColor: AppTheme.waterBlueDark,
                      overlayColor: AppTheme.waterBlue.withOpacity(0.2),
                    ),
                    child: Slider(
                      value: _goalMl,
                      min: AppConstants.minDailyGoal.toDouble(),
                      max: AppConstants.maxDailyGoal.toDouble(),
                      divisions: 25,
                      onChanged: (val) => setState(() => _goalMl = val),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${AppConstants.minDailyGoal} ml',
                          style: theme.textTheme.bodyMedium),
                      Text('${AppConstants.maxDailyGoal} ml',
                          style: theme.textTheme.bodyMedium),
                    ],
                  ),
                ],
              )),

          const SizedBox(height: 20),

          // ── Hatırlatıcılar ──
          _sectionTitle(context, AppStrings.remindersSection, cs),
          _card(isDark,
              child: Column(
                children: [
                  _reminderRow(context, AppStrings.morning, '09:00', _morning,
                          (v) => setState(() => _morning = v)),
                  Divider(color: Theme.of(context).dividerColor, height: 1),
                  _reminderRow(context, AppStrings.noon, '13:00', _noon,
                          (v) => setState(() => _noon = v)),
                  Divider(color: Theme.of(context).dividerColor, height: 1),
                  _reminderRow(context, AppStrings.evening, '20:00', _evening,
                          (v) => setState(() => _evening = v)),
                ],
              )),

          const SizedBox(height: 28),

          ElevatedButton(
            onPressed: _save,
            child: Text(AppStrings.confirm),
          ),

          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title, ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: cs.onSurface.withOpacity(0.5),
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _card(bool isDark, {required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppConstants.paddingS),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppTheme.borderDark : AppTheme.borderLight,
        ),
      ),
      child: child,
    );
  }

  Widget _icon(IconData icon, Color color) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: color, size: 18),
    );
  }

  Widget _langOption(BuildContext context, String code, String flag,
      String label, String currentLang) {
    final isSelected = currentLang == code;
    return Expanded(
      child: GestureDetector(
        onTap: () => ref.read(languageProvider.notifier).setLanguage(code),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? AppTheme.waterBlue.withOpacity(0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color:
              isSelected ? AppTheme.waterBlue : AppTheme.borderLight,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(flag, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontWeight:
                  isSelected ? FontWeight.w700 : FontWeight.w400,
                  color: isSelected
                      ? AppTheme.waterBlueDark
                      : AppTheme.textSecondary,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _reminderRow(BuildContext context, String title, String time,
      bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(title, style: Theme.of(context).textTheme.bodyLarge),
          const Spacer(),
          Text(time, style: Theme.of(context).textTheme.bodyMedium),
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