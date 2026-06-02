import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/app_strings.dart';
import '../../core/language_provider.dart';
import '../../core/theme.dart';
import '../auth/user_provider.dart';
import '../hydration/hydration_provider.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _barAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _barAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    );
    // Kısa gecikme sonra animasyonu başlat
    Future.delayed(const Duration(milliseconds: 120), () {
      if (mounted) _animController.forward();
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(languageProvider);
    final isTr = AppStrings.isTurkish;
    final user = ref.watch(userProvider);
    final historyAsync = ref.watch(weeklyHistoryProvider);
    final hydration = ref.watch(hydrationProvider);
    final todayMl = ref.watch(todayTotalMlProvider);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── Üst bar ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded),
                    onPressed: () => Navigator.pop(context),
                    color: cs.onSurface.withValues(alpha: 0.6),
                  ),
                  Text(AppStrings.history, style: tt.displayMedium),
                ],
              ),
            ),

            // ── İçerik ──
            Expanded(
              child: historyAsync.when(
                loading: () =>
                const Center(child: CircularProgressIndicator()),
                error: (_, __) => const SizedBox(),
                data: (history) {
                  final activeDays =
                  history.values.where((ml) => ml > 0).toList();
                  final avgMl = activeDays.isEmpty
                      ? 0
                      : (activeDays.fold(0, (a, b) => a + b) /
                      activeDays.length)
                      .round();
                  final bestMl = activeDays.isEmpty
                      ? 0
                      : activeDays.reduce((a, b) => a > b ? a : b);
                  final goalDays = history.values
                      .where((ml) => ml >= user.dailyGoalMl)
                      .length;
                  final hasData = activeDays.isNotEmpty;

                  return SingleChildScrollView(
                    padding:
                    const EdgeInsets.fromLTRB(20, 4, 20, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        // ── Hero kart ──
                        _HeroCard(
                          todayMl: todayMl,
                          goalMl: user.dailyGoalMl,
                          streakDays: hydration.streakDays,
                          isTr: isTr,
                          cs: cs,
                        ),

                        const SizedBox(height: 12),

                        // ── Küçük stat kartları ──
                        Row(
                          children: [
                            _StatCard(
                              label: isTr ? 'Günlük Ort.' : 'Daily Avg.',
                              value: '$avgMl',
                              unit: 'ml',
                              cs: cs,
                            ),
                            const SizedBox(width: 10),
                            _StatCard(
                              label: isTr ? 'En İyi Gün' : 'Best Day',
                              value: '$bestMl',
                              unit: 'ml',
                              cs: cs,
                            ),
                            const SizedBox(width: 10),
                            _StatCard(
                              label:
                              isTr ? 'Hedef Günü' : 'Goal Days',
                              value: '$goalDays',
                              unit: isTr ? 'gün ✅' : 'days ✅',
                              cs: cs,
                            ),
                          ],
                        ),

                        const SizedBox(height: 28),

                        // ── Grafik başlığı ──
                        Text(
                          AppStrings.last7Days,
                          style: TextStyle(
                            fontSize: 13,
                            color: cs.onSurface.withValues(alpha: 0.45),
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.4,
                          ),
                        ),

                        const SizedBox(height: 14),

                        // ── Bar Chart ──
                        if (!hasData)
                          SizedBox(
                            height: 200,
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text('🌱',
                                      style:
                                      TextStyle(fontSize: 48)),
                                  const SizedBox(height: 12),
                                  Text(
                                    isTr
                                        ? 'Henüz kayıt yok\nSu içmeye başla!'
                                        : 'No records yet\nStart drinking!',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: cs.onSurface
                                          .withValues(alpha: 0.4),
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          AnimatedBuilder(
                            animation: _barAnim,
                            builder: (context, _) {
                              return SizedBox(
                                height: 260,
                                child: _WeeklyBarChart(
                                  history: history,
                                  goalMl: user.dailyGoalMl,
                                  isTr: isTr,
                                  animValue: _barAnim.value,
                                ),
                              );
                            },
                          ),

                        const SizedBox(height: 16),

                        // ── Gösterge ──
                        if (hasData)
                          Wrap(
                            spacing: 14,
                            runSpacing: 8,
                            children: [
                              _Legend(
                                color: AppTheme.waterBlue,
                                label: isTr
                                    ? 'Hedefe ulaşılmadı'
                                    : 'Below goal',
                              ),
                              _Legend(
                                color: AppTheme.planetGreen,
                                label: isTr
                                    ? 'Hedef tamamlandı'
                                    : 'Goal reached',
                              ),
                              _Legend(
                                color: const Color(0xFFFFC107),
                                label: isTr
                                    ? 'Süper gün (1.5×) ✨'
                                    : 'Super day (1.5×) ✨',
                              ),
                            ],
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// Hero Kart — bugün + seri
// ─────────────────────────────────────────
class _HeroCard extends StatelessWidget {
  final int todayMl;
  final int goalMl;
  final int streakDays;
  final bool isTr;
  final ColorScheme cs;

  const _HeroCard({
    required this.todayMl,
    required this.goalMl,
    required this.streakDays,
    required this.isTr,
    required this.cs,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (todayMl / goalMl).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cs.onSurface.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Sol: bugün içilen
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isTr ? 'Bugün içilen' : 'Today\'s intake',
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurface.withValues(alpha: 0.5),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$todayMl',
                      style: TextStyle(
                        fontSize: 44,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '/ $goalMl ml',
                      style: TextStyle(
                        fontSize: 14,
                        color: cs.onSurface.withValues(alpha: 0.35),
                      ),
                    ),
                  ],
                ),
              ),

              // Sağ: seri kutusu
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: cs.onSurface.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Text(
                      '$streakDays',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isTr ? 'günlük seri' : 'day streak',
                      style: TextStyle(
                        fontSize: 11,
                        color: cs.onSurface.withValues(alpha: 0.45),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Progress bar
          _ProgressBar(progress: progress, cs: cs),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────
// Progress bar (hero içinde)
// ─────────────────────────────────────────
class _ProgressBar extends StatelessWidget {
  final double progress;
  final ColorScheme cs;

  const _ProgressBar({required this.progress, required this.cs});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Stack(
                children: [
                  // Arka plan
                  Container(
                    height: 6,
                    width: totalWidth,
                    color: cs.onSurface.withValues(alpha: 0.08),
                  ),
                  // Dolgu
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.easeOutCubic,
                    height: 6,
                    width: totalWidth * progress,
                    decoration: BoxDecoration(
                      color: progress >= 1.0
                          ? AppTheme.planetGreen
                          : AppTheme.waterBlue,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${(progress * 100).round()}%',
              style: TextStyle(
                fontSize: 11,
                color: cs.onSurface.withValues(alpha: 0.35),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        );
      },
    );
  }
}

// ─────────────────────────────────────────
// Küçük stat kart
// ─────────────────────────────────────────
class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final ColorScheme cs;

  const _StatCard({
    required this.label,
    required this.value,
    required this.unit,
    required this.cs,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding:
        const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: cs.onSurface.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: cs.onSurface.withValues(alpha: 0.45),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
                height: 1.0,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              unit,
              style: TextStyle(
                fontSize: 11,
                color: cs.onSurface.withValues(alpha: 0.35),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// Gösterge
// ─────────────────────────────────────────
class _Legend extends StatelessWidget {
  final Color color;
  final String label;

  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration:
          BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context)
                .colorScheme
                .onSurface
                .withValues(alpha: 0.45),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────
// Bar Chart — animasyonlu + hedef çizgisi
// ─────────────────────────────────────────
class _WeeklyBarChart extends StatelessWidget {
  final Map<String, int> history;
  final int goalMl;
  final bool isTr;

  /// 0.0 → 1.0 arası animasyon değeri
  final double animValue;

  const _WeeklyBarChart({
    required this.history,
    required this.goalMl,
    required this.isTr,
    required this.animValue,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final sortedEntries = history.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    final dayLabels = _buildDayLabels(sortedEntries);
    final maxMl = history.values.isEmpty
        ? goalMl.toDouble()
        : history.values.reduce((a, b) => a > b ? a : b).toDouble();
    final maxY = (maxMl > goalMl * 1.5 ? maxMl * 1.1 : goalMl * 1.75);

    final barGroups =
    sortedEntries.asMap().entries.map((entry) {
      final index = entry.key;
      final ml = entry.value.value;
      final isGold = ml >= goalMl * 1.5;
      final reached = ml >= goalMl;

      // Animasyon: bar yüksekliğini animValue ile çarp
      final animatedY =
      ml == 0 ? 0.0 : (ml.toDouble() * animValue);

      // Renk: altın > hedef > mavi
      final barColor = isGold
          ? const Color(0xFFFFC107)
          : reached
          ? AppTheme.planetGreen
          : AppTheme.waterBlue;

      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: animatedY,
            width: 26,
            borderRadius:
            const BorderRadius.vertical(top: Radius.circular(7)),
            color: barColor,
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY: maxY,
              color: cs.onSurface.withValues(alpha: 0.04),
            ),
          ),
        ],
      );
    }).toList();

    return BarChart(
      BarChartData(
        maxY: maxY,
        barGroups: barGroups,

        // ── Grid ──
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: goalMl / 2,
          getDrawingHorizontalLine: (_) => FlLine(
            color: cs.onSurface.withValues(alpha: 0.06),
            strokeWidth: 1,
          ),
        ),

        // ── Kenarlık yok ──
        borderData: FlBorderData(show: false),

        // ── Eksen etiketleri ──
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: goalMl / 2,
              reservedSize: 44,
              getTitlesWidget: (value, _) {
                if (value == 0) return const SizedBox();
                final label = value >= 1000
                    ? '${(value / 1000).toStringAsFixed(1)}L'
                    : '${value.toInt()}';
                return Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: cs.onSurface.withValues(alpha: 0.35),
                  ),
                );
              },
            ),
          ),
          rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= dayLabels.length) {
                  return const SizedBox();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    dayLabels[index],
                    style: TextStyle(
                      fontSize: 11,
                      color: cs.onSurface.withValues(alpha: 0.45),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                );
              },
            ),
          ),
        ),

        // ── Hedef çizgisi (ExtraLine) ──
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            HorizontalLine(
              y: goalMl.toDouble(),
              color: cs.onSurface.withValues(alpha: 0.25),
              strokeWidth: 1.2,
              dashArray: [6, 4],
              label: HorizontalLineLabel(
                show: true,
                alignment: Alignment.topRight,
                padding:
                const EdgeInsets.only(right: 6, bottom: 4),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurface.withValues(alpha: 0.35),
                ),
                labelResolver: (_) =>
                isTr ? 'hedef' : 'goal',
              ),
            ),
          ],
        ),

        // ── Tooltip ──
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            tooltipRoundedRadius: 8,
            tooltipPadding: const EdgeInsets.symmetric(
                horizontal: 10, vertical: 6),
            getTooltipItem: (group, _, rod, __) {
              // Animasyon sırasında gerçek değeri göster
              final index = group.x;
              final entries = sortedEntries;
              if (index < 0 || index >= entries.length) {
                return null;
              }
              final realMl = entries[index].value;
              if (realMl == 0) return null;
              return BarTooltipItem(
                '$realMl ml',
                TextStyle(
                  color: cs.onSurface,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              );
            },
          ),
        ),
      ),
      swapAnimationDuration: Duration.zero, // Kendi animasyonumuzu kullanıyoruz
    );
  }

  List<String> _buildDayLabels(
      List<MapEntry<String, int>> entries) {
    final trDays = [
      'Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'
    ];
    final enDays = [
      'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'
    ];

    return entries.map((e) {
      final date = DateTime.tryParse(e.key);
      if (date == null) return '';
      final weekday = date.weekday - 1;
      return isTr ? trDays[weekday] : enDays[weekday];
    }).toList();
  }
}