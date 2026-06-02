import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme.dart';
import '../../core/app_strings.dart';
import '../../core/language_provider.dart';
import '../../core/theme_provider.dart';
import '../../core/planet_theme.dart';
import '../../shared/widgets/planet_painter.dart';

// ─── Provider ────────────────────────────────────────────────────────────────

final friendProfileProvider =
FutureProvider.family<Map<String, dynamic>, String>((ref, userId) async {
  final client = Supabase.instance.client;

  final userRow = await client
      .from('users')
      .select('name, daily_goal_ml, profile_code, avatar_color, planet_type')
      .eq('id', userId)
      .single();

  final now = DateTime.now();
  final todayStart = DateTime(now.year, now.month, now.day).toIso8601String();
  final todayEnd =
  DateTime(now.year, now.month, now.day, 23, 59, 59).toIso8601String();

  final todayLogs = await client
      .from('water_logs')
      .select('amount_ml')
      .eq('user_id', userId)
      .gte('logged_at', todayStart)
      .lte('logged_at', todayEnd);

  final todayMl = (todayLogs as List)
      .fold<int>(0, (sum, row) => sum + (row['amount_ml'] as int));

  final weekStart = now.subtract(const Duration(days: 6));
  final weekStartStr =
  DateTime(weekStart.year, weekStart.month, weekStart.day)
      .toIso8601String();

  final weekLogs = await client
      .from('water_logs')
      .select('amount_ml, logged_at')
      .eq('user_id', userId)
      .gte('logged_at', weekStartStr);

  final dailyTotals = <String, int>{};
  for (final log in weekLogs as List) {
    final date = DateTime.parse(log['logged_at'] as String);
    final key =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    dailyTotals[key] = (dailyTotals[key] ?? 0) + (log['amount_ml'] as int);
  }

  final goalMl = userRow['daily_goal_ml'] as int;
  final activeDays = dailyTotals.values.where((ml) => ml > 0).toList();
  final avgMl = activeDays.isEmpty
      ? 0
      : (activeDays.fold(0, (a, b) => a + b) / activeDays.length).round();
  final goalDays = dailyTotals.values.where((ml) => ml >= goalMl).length;

  int streak = 0;
  var checkDate = DateTime(now.year, now.month, now.day);
  while (true) {
    final key =
        '${checkDate.year}-${checkDate.month.toString().padLeft(2, '0')}-${checkDate.day.toString().padLeft(2, '0')}';
    if ((dailyTotals[key] ?? 0) >= goalMl) {
      streak++;
      checkDate = checkDate.subtract(const Duration(days: 1));
    } else {
      break;
    }
  }

  return {
    'name': userRow['name'],
    'daily_goal_ml': goalMl,
    'profile_code': userRow['profile_code'],
    'avatar_color': userRow['avatar_color'],
    'planet_type': userRow['planet_type'] ?? 'earth',
    'today_ml': todayMl,
    'avg_ml': avgMl,
    'goal_days': goalDays,
    'streak': streak,
  };
});

// ─── Screen ──────────────────────────────────────────────────────────────────

class FriendProfileScreen extends ConsumerStatefulWidget {
  final String userId;
  final String name;

  const FriendProfileScreen({
    super.key,
    required this.userId,
    required this.name,
  });

  @override
  ConsumerState<FriendProfileScreen> createState() =>
      _FriendProfileScreenState();
}

class _FriendProfileScreenState extends ConsumerState<FriendProfileScreen> {
  @override
  void initState() {
    super.initState();
    // Ekran her açıldığında provider'ı invalidate et → taze veri çekilir
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.invalidate(friendProfileProvider(widget.userId));
    });
  }

  Future<void> _refresh() async {
    ref.invalidate(friendProfileProvider(widget.userId));
    // Provider yeniden build olana kadar bekle
    await ref.read(friendProfileProvider(widget.userId).future);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(languageProvider);
    ref.watch(themeProvider);

    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final profileAsync = ref.watch(friendProfileProvider(widget.userId));

    return Scaffold(
      backgroundColor: cs.background,
      body: SafeArea(
        child: profileAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(AppStrings.errorOccurred,
                    style:
                    TextStyle(color: cs.onSurface.withOpacity(0.5))),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _refresh,
                  child: Text(AppStrings.isTurkish
                      ? 'Tekrar dene'
                      : 'Try again'),
                ),
              ],
            ),
          ),
          data: (profile) => RefreshIndicator(
            onRefresh: _refresh,
            color: _accentFromProfile(profile),
            child: _buildBody(context, profile, cs, tt),
          ),
        ),
      ),
    );
  }

  Color _accentFromProfile(Map<String, dynamic> profile) {
    final planetType =
    planetTypeFromKey(profile['planet_type'] as String?);
    return PlanetPalette.of(planetType).accent;
  }

  Widget _buildBody(
      BuildContext context,
      Map<String, dynamic> profile,
      ColorScheme cs,
      TextTheme tt,
      ) {
    final todayMl = profile['today_ml'] as int;
    final goalMl = profile['daily_goal_ml'] as int;
    final progress = (todayMl / goalMl).clamp(0.0, 1.0);
    final avgMl = profile['avg_ml'] as int;
    final goalDays = profile['goal_days'] as int;
    final streak = profile['streak'] as int;
    final planetType =
    planetTypeFromKey(profile['planet_type'] as String?);
    final palette = PlanetPalette.of(planetType);
    final accentColor = palette.accent;

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(), // pull-to-refresh için
      slivers: [
        // ── App Bar ──────────────────────────────────────────────────
        SliverAppBar(
          expandedHeight: 300,
          pinned: true,
          backgroundColor: cs.background,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded,
                color: cs.onSurface, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          // Sağ üstte manuel yenile butonu
          actions: [
            IconButton(
              icon: Icon(Icons.refresh_rounded,
                  color: cs.onSurface.withOpacity(0.5), size: 20),
              onPressed: _refresh,
            ),
          ],
          flexibleSpace: FlexibleSpaceBar(
            background: _PlanetHeader(
              progress: progress,
              planetType: planetType,
              accentColor: accentColor,
              name: profile['name'] as String,
              profileCode: profile['profile_code'] as String,
              cs: cs,
              tt: tt,
            ),
          ),
        ),

        // ── İçerik ───────────────────────────────────────────────────
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    AppStrings.planetStatus(progress),
                    style: tt.bodySmall?.copyWith(
                      color: accentColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              _TodayCard(
                todayMl: todayMl,
                goalMl: goalMl,
                progress: progress,
                accentColor: accentColor,
                cs: cs,
                tt: tt,
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  _StatCard(
                    icon: '📅',
                    label: AppStrings.last7Days,
                    value: '$avgMl ml',
                    accentColor: accentColor,
                    cs: cs,
                    tt: tt,
                  ),
                  const SizedBox(width: 10),
                  _StatCard(
                    icon: '🔥',
                    label: AppStrings.streak,
                    value: '$streak ${AppStrings.days}',
                    accentColor: accentColor,
                    cs: cs,
                    tt: tt,
                  ),
                  const SizedBox(width: 10),
                  _StatCard(
                    icon: '✅',
                    label: AppStrings.goal,
                    value: '$goalDays/7',
                    accentColor: accentColor,
                    cs: cs,
                    tt: tt,
                  ),
                ],
              ),
              const SizedBox(height: 24),

              _NudgeButton(
                userId: widget.userId,
                profile: profile,
                accentColor: accentColor,
              ),
            ]),
          ),
        ),
      ],
    );
  }
}

// ─── Planet Header ────────────────────────────────────────────────────────────

class _PlanetHeader extends StatelessWidget {
  final double progress;
  final PlanetType planetType;
  final Color accentColor;
  final String name;
  final String profileCode;
  final ColorScheme cs;
  final TextTheme tt;

  const _PlanetHeader({
    required this.progress,
    required this.planetType,
    required this.accentColor,
    required this.name,
    required this.profileCode,
    required this.cs,
    required this.tt,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accentColor.withOpacity(0.08),
            cs.background,
          ],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 56),
          _AnimatedPlanet(progress: progress, planetType: planetType),
          const SizedBox(height: 16),
          Text(
            name,
            style: tt.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '#$profileCode',
            style: tt.bodySmall?.copyWith(
              color: accentColor,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

// ─── Animated Planet ─────────────────────────────────────────────────────────

class _AnimatedPlanet extends StatefulWidget {
  final double progress;
  final PlanetType planetType;

  const _AnimatedPlanet(
      {required this.progress, required this.planetType});

  @override
  State<_AnimatedPlanet> createState() => _AnimatedPlanetState();
}

class _AnimatedPlanetState extends State<_AnimatedPlanet>
    with TickerProviderStateMixin {
  late final AnimationController _waveCtrl;
  late final AnimationController _progressCtrl;
  late Animation<double> _progressAnim;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
    _progressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _progressAnim = AlwaysStoppedAnimation(widget.progress);
    _progressCtrl.forward();
  }

  @override
  void didUpdateWidget(_AnimatedPlanet old) {
    super.didUpdateWidget(old);
    if (old.progress != widget.progress) {
      _progressAnim = Tween<double>(
        begin: old.progress,
        end: widget.progress,
      ).animate(CurvedAnimation(
          parent: _progressCtrl, curve: Curves.easeInOut));
      _progressCtrl
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    _progressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_waveCtrl, _progressCtrl]),
      builder: (context, _) {
        final p = (_progressAnim.value as double).clamp(0.0, 1.0);
        final crackOpacity =
        p < 0.45 ? (1.0 - p / 0.45).clamp(0.0, 1.0) : 0.0;
        final cloudOpacity =
        p > 0.55 ? ((p - 0.55) / 0.25).clamp(0.0, 1.0) : 0.0;
        final glowOpacity =
        p > 0.60 ? ((p - 0.60) / 0.40).clamp(0.0, 1.0) : 0.0;

        return SizedBox(
          width: 160,
          height: 160,
          child: CustomPaint(
            painter: PlanetPainter(
              progress: p,
              wavePhase: _waveCtrl.value * math.pi * 2,
              crackOpacity: crackOpacity,
              cloudOpacity: cloudOpacity,
              glowOpacity: glowOpacity,
              planetType: widget.planetType,
            ),
          ),
        );
      },
    );
  }
}

// ─── Today Card ───────────────────────────────────────────────────────────────

class _TodayCard extends StatelessWidget {
  final int todayMl;
  final int goalMl;
  final double progress;
  final Color accentColor;
  final ColorScheme cs;
  final TextTheme tt;

  const _TodayCard({
    required this.todayMl,
    required this.goalMl,
    required this.progress,
    required this.accentColor,
    required this.cs,
    required this.tt,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accentColor.withOpacity(0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.water_drop_rounded,
                  size: 14, color: accentColor.withOpacity(0.7)),
              const SizedBox(width: 6),
              Text(
                AppStrings.isTurkish ? 'Bugün içilen' : "Today's intake",
                style: tt.bodySmall
                    ?.copyWith(color: cs.onSurface.withOpacity(0.5)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$todayMl',
                style: tt.displayLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: cs.onSurface,
                  fontSize: 44,
                  height: 1.0,
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  '/ $goalMl ml',
                  style: tt.bodyLarge?.copyWith(
                      color: cs.onSurface.withOpacity(0.35)),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${(progress * 100).round()}%',
                  style: tt.labelMedium?.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
              children: [
                Container(
                    height: 8,
                    color: cs.onSurface.withOpacity(0.07)),
                FractionallySizedBox(
                  widthFactor: progress,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 600),
                    height: 8,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          accentColor.withOpacity(0.7),
                          accentColor,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Stat Card ────────────────────────────────────────────────────────────────

class _StatCard extends StatelessWidget {
  final String icon;
  final String label;
  final String value;
  final Color accentColor;
  final ColorScheme cs;
  final TextTheme tt;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.accentColor,
    required this.cs,
    required this.tt,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding:
        const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accentColor.withOpacity(0.08)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(icon, style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 8),
            Text(
              value,
              style: tt.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: tt.bodySmall
                  ?.copyWith(color: cs.onSurface.withOpacity(0.4)),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Nudge Button ─────────────────────────────────────────────────────────────

class _NudgeButton extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> profile;
  final Color accentColor;

  const _NudgeButton({
    required this.userId,
    required this.profile,
    required this.accentColor,
  });

  @override
  State<_NudgeButton> createState() => _NudgeButtonState();
}

class _NudgeButtonState extends State<_NudgeButton> {
  bool _loading = false;
  bool _sent = false;

  Future<void> _sendNudge() async {
    setState(() => _loading = true);
    try {
      final currentUser = Supabase.instance.client.auth.currentUser;
      if (currentUser == null) return;

      final senderRow = await Supabase.instance.client
          .from('users')
          .select('name')
          .eq('id', currentUser.id)
          .single();
      final senderName = senderRow['name'] as String;

      final res = await Supabase.instance.client.functions.invoke(
        'send-nudge',
        body: {
          'receiver_id': widget.userId,
          'sender_name': senderName
        },
      );

      if (!mounted) return;

      if (res.status == 200) {
        setState(() => _sent = true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppStrings.isTurkish
                  ? '💧 ${widget.profile['name']} adlı kişiye bildirim gönderildi!'
                  : '💧 Reminder sent to ${widget.profile['name']}!',
            ),
            backgroundColor: widget.accentColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
          ),
        );
        await Future.delayed(const Duration(seconds: 3));
        if (mounted) setState(() => _sent = false);
      } else {
        throw Exception('status: ${res.status}');
      }
    } catch (e) {
      debugPrint('NUDGE HATA: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.isTurkish
                ? 'Bildirim gönderilemedi 😕'
                : 'Could not send reminder 😕',
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      height: 54,
      decoration: BoxDecoration(
        color: _sent
            ? Colors.green.withOpacity(0.15)
            : widget.accentColor.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _sent
              ? Colors.green.withOpacity(0.3)
              : widget.accentColor.withOpacity(0.25),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: (_loading || _sent) ? null : _sendNudge,
          borderRadius: BorderRadius.circular(16),
          child: Center(
            child: _loading
                ? SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: widget.accentColor,
              ),
            )
                : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _sent ? '✅' : '💧',
                  style: const TextStyle(fontSize: 18),
                ),
                const SizedBox(width: 10),
                Text(
                  _sent
                      ? (AppStrings.isTurkish
                      ? 'Bildirim gönderildi!'
                      : 'Reminder sent!')
                      : (AppStrings.isTurkish
                      ? 'Su iç hatırlatması gönder'
                      : 'Send drink reminder'),
                  style: TextStyle(
                    color: _sent
                        ? Colors.green
                        : widget.accentColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}