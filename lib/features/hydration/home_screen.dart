import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/language_provider.dart';
import '../../core/planet_theme.dart';
import '../../core/profile_service.dart';
import '../../core/theme.dart';
import '../../core/app_strings.dart';
import '../aqua/aqua_screen.dart';
import '../auth/user_provider.dart';
import '../history/history_screen.dart';
import '../planet/animated_planet.dart';
import 'hydration_provider.dart';
import 'water_bottom_sheet.dart';
import '../settings/settings_screen.dart';
import '../auth/profile_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  void _showWaterSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const WaterBottomSheet(),
    );
  }

  void _showPlanetPicker(BuildContext context, WidgetRef ref) {
    final user        = ref.read(userProvider);
    final currentType = planetTypeFromKey(user.planetType);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _PlanetPickerSheet(
        current: currentType,
        onSelected: (type) async {
          ref.read(userProvider.notifier).updateUser(
            user.copyWith(planetType: type.key),
          );
          final uid = Supabase.instance.client.auth.currentUser?.id;
          if (uid != null) {
            await ProfileService().updatePlanetType(uid, type.key);
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(languageProvider);

    final user        = ref.watch(userProvider);
    final hydration   = ref.watch(hydrationProvider);
    final progress    = ref.watch(todayProgressProvider);
    final totalMl     = ref.watch(todayTotalMlProvider);
    final remainingMl = ref.watch(remainingMlProvider);
    final planetType  = planetTypeFromKey(user.planetType);
    final palette     = PlanetPalette.of(planetType);

    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const ProfileScreen())),
                    child: CircleAvatar(
                      radius: 20,
                      backgroundColor: palette.accent.withOpacity(0.18),
                      child: Text(
                        user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: palette.accent,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${AppStrings.hello}, ${user.name}',
                          style: tt.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold, color: cs.onSurface),
                        ),
                        if (hydration.streakDays > 0)
                          Text(
                            '🔥 ${hydration.streakDays} ${AppStrings.streakDays}',
                            style: tt.bodySmall
                                ?.copyWith(color: cs.onSurface.withOpacity(0.55)),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.bar_chart_rounded),
                    onPressed: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const HistoryScreen())),
                  ),
                  IconButton(
                    icon: const Icon(Icons.tune_rounded),
                    onPressed: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const SettingsScreen())),
                  ),
                ],
              ),
            ),

            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: () => _showPlanetPicker(context, ref),
                    child: Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        AnimatedScale(
                          scale: 0.95 + (progress * 0.10),
                          duration: const Duration(milliseconds: 400),
                          curve: Curves.easeOut,
                          child: AnimatedPlanet(
                            progress:   progress,
                            size:       MediaQuery.of(context).size.width * 0.70,
                            planetType: planetType,
                          ),
                        ),
                        Positioned(
                          bottom: 6,
                          child: _PlanetChip(palette: palette, type: planetType),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  Text(
                    '$totalMl ml',
                    style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '${AppStrings.goal}: ${user.dailyGoalMl} ml',
                    style: TextStyle(color: cs.onSurface.withOpacity(0.50)),
                  ),
                  const SizedBox(height: 6),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 400),
                    child: Text(
                      progress < 1
                          ? '$remainingMl ml ${AppStrings.remaining}'
                          : '🎉 ${AppStrings.completed}',
                      key: ValueKey(progress < 1),
                      style: TextStyle(
                        color: progress < 1
                            ? cs.onSurface.withOpacity(0.55)
                            : palette.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: progress),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOut,
                  builder: (_, val, __) => LinearProgressIndicator(
                    value: val,
                    minHeight: 12,
                    backgroundColor: cs.surfaceVariant,
                    valueColor: AlwaysStoppedAnimation(
                      progress >= 1 ? palette.accent : palette.waterSurface.withOpacity(1),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const AquaScreen())),
                      child: Container(
                        height: 56,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: cs.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: cs.outlineVariant),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 32, height: 32,
                              decoration: const BoxDecoration(shape: BoxShape.circle),
                              clipBehavior: Clip.antiAlias,
                              child: Image.asset('assets/aqua.png', fit: BoxFit.cover),
                            ),
                            const SizedBox(width: 8),
                            Text(AppStrings.aquaName,
                                style: const TextStyle(fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: GestureDetector(
                      onTap: () => _showWaterSheet(context),
                      child: Container(
                        height: 56,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [
                            palette.waterSurface.withOpacity(1),
                            palette.waterDeep,
                          ]),
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: palette.accent.withOpacity(0.30),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.water_drop, color: Colors.white),
                            const SizedBox(width: 8),
                            Text(
                              AppStrings.drinkWater,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16),
                            ),
                          ],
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
}

class _PlanetChip extends StatelessWidget {
  final PlanetPalette palette;
  final PlanetType type;
  const _PlanetChip({required this.palette, required this.type});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: cs.surface.withOpacity(0.88),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.accent.withOpacity(0.30)),
        boxShadow: [
          BoxShadow(
            color: palette.accent.withOpacity(0.10),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.swap_horiz_rounded, size: 13, color: palette.accent),
          const SizedBox(width: 5),
          Text(
            type.label(AppStrings.isTurkish),
            style: TextStyle(
              fontSize: 12,
              color: palette.accent,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanetPickerSheet extends StatefulWidget {
  final PlanetType current;
  final ValueChanged<PlanetType> onSelected;
  const _PlanetPickerSheet({required this.current, required this.onSelected});

  @override
  State<_PlanetPickerSheet> createState() => _PlanetPickerSheetState();
}

class _PlanetPickerSheetState extends State<_PlanetPickerSheet> {
  late PlanetType _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.current;
  }

  @override
  Widget build(BuildContext context) {
    final cs      = Theme.of(context).colorScheme;
    final tt      = Theme.of(context).textTheme;
    final isDark  = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
          20, 12, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40, height: 4,
            decoration: BoxDecoration(
              color: cs.onSurface.withOpacity(0.12),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            AppStrings.isTurkish ? 'Gezegenini Değiştir' : 'Change Your Planet',
            style: tt.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: 18),
          ...PlanetType.values.map((type) {
            final palette = PlanetPalette.of(type);
            final isSel   = _selected == type;

            // Dark modda seçili kart arka planı biraz daha açık olsun
            final cardBg = isSel
                ? palette.accent.withOpacity(isDark ? 0.20 : 0.10)
                : (isDark
                ? AppTheme.surfaceDark
                : cs.surfaceVariant);

            // İsim rengi: seçiliyse accent, değilse her zaman onSurface (dark modda beyaz)
            final nameColor = isSel ? palette.accent : cs.onSurface;

            return GestureDetector(
              onTap: () {
                setState(() => _selected = type);
                widget.onSelected(type);
                Navigator.pop(context);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOut,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isSel
                        ? palette.accent
                        : cs.onSurface.withOpacity(0.10),
                    width: isSel ? 2 : 1,
                  ),
                  boxShadow: isSel
                      ? [BoxShadow(
                    color: palette.accent.withOpacity(0.15),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  )]
                      : [],
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 54, height: 54,
                      child: AnimatedPlanet(
                        progress:   0.60,
                        size:       54,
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
                              color: nameColor,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            type.desc(AppStrings.isTurkish),
                            style: tt.bodySmall?.copyWith(
                              color: cs.onSurface.withOpacity(0.50),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: isSel
                          ? Icon(Icons.check_circle_rounded,
                          key: const ValueKey(true),
                          color: palette.accent, size: 22)
                          : Icon(Icons.radio_button_unchecked_rounded,
                          key: const ValueKey(false),
                          color: cs.onSurface.withOpacity(0.20), size: 22),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}