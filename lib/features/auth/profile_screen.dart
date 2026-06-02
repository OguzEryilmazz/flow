import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../core/profile_service.dart';
import '../../core/app_strings.dart';
import '../../core/fcm_service.dart';
import '../social/friends_screen.dart';
import '../social/friend_provider.dart';
import 'onboarding_screen.dart';
import 'user_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  Map<String, dynamic>? _profile;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.invalidate(leaderboardProvider);
      ref.invalidate(friendsProvider);
      ref.invalidate(pendingRequestsProvider);
    });
  }

  Future<void> _loadProfile() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;
    final profile = await ProfileService().getProfile(userId);
    if (mounted) {
      setState(() {
        _profile = profile;
        _isLoading = false;
      });
    }
  }

  Future<void> _signOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        final tt = Theme.of(ctx).textTheme;
        return AlertDialog(
          backgroundColor: cs.surface,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20)),
          title: Text(AppStrings.signOutConfirmTitle,
              style: tt.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700, color: cs.onSurface)),
          content: Text(AppStrings.signOutConfirmBody,
              style: tt.bodyMedium
                  ?.copyWith(color: cs.onSurface.withOpacity(0.7))),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(AppStrings.cancel,
                  style: TextStyle(
                      color: cs.onSurface.withOpacity(0.5))),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(AppStrings.signOut,
                  style: const TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.w600)),
            ),
          ],
        );
      },
    );
    if (confirm != true) return;

    await Supabase.instance.client.auth.signOut();
    await ref.read(userProvider.notifier).clearUser();

    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const OnboardingScreen()),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final user = ref.watch(userProvider);

    final profileCode = _profile?['profile_code'] as String?;
    final username = _profile?['username'] as String?;

    final leaderAsync = ref.watch(leaderboardProvider);
    final friendsAsync = ref.watch(friendsProvider);
    final pendingAsync = ref.watch(pendingRequestsProvider);

    if (_isLoading) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: cs.background,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: _ProfileHeader(
              user: user,
              username: username,
              profileCode: profileCode,
              cs: cs,
              tt: tt,
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const SizedBox(height: 16),
                leaderAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (board) =>
                      _buildLeaderboardCard(board, friendsAsync, cs, tt),
                ),
                const SizedBox(height: 12),
                _buildFriendsCard(friendsAsync, pendingAsync, cs, tt),
                const SizedBox(height: 32),
                OutlinedButton.icon(
                  onPressed: _signOut,
                  icon: const Icon(Icons.logout,
                      color: Colors.red, size: 18),
                  label: Text(AppStrings.signOut,
                      style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.w600)),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                        color: Colors.red.withOpacity(0.4)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeaderboardCard(
      List<Map<String, dynamic>> board,
      AsyncValue<List<Map<String, dynamic>>> friendsAsync,
      ColorScheme cs,
      TextTheme tt,
      ) {
    if (board.isEmpty) return const SizedBox.shrink();
    final friendCount = friendsAsync.valueOrNull?.length ?? 0;
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const FriendsScreen()),
      ).then((_) {
        ref.invalidate(leaderboardProvider);
        ref.invalidate(friendsProvider);
      }),
      child: _ProfileLeaderboardCard(
        board: board,
        friendCount: friendCount,
        isDark: Theme.of(context).brightness == Brightness.dark,
        cs: cs,
        tt: tt,
      ),
    );
  }

  Widget _buildFriendsCard(
      AsyncValue<List<Map<String, dynamic>>> friendsAsync,
      AsyncValue<List<Map<String, dynamic>>> pendingAsync,
      ColorScheme cs,
      TextTheme tt,
      ) {
    final friendCount = friendsAsync.valueOrNull?.length ?? 0;
    final pendingCount = pendingAsync.valueOrNull?.length ?? 0;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const FriendsScreen()),
      ).then((_) {
        ref.invalidate(friendsProvider);
        ref.invalidate(pendingRequestsProvider);
        ref.invalidate(leaderboardProvider);
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.waterBlue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.people_rounded,
                  color: AppTheme.waterBlue, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(AppStrings.friends,
                      style: tt.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface)),
                  Text(
                    friendCount == 0
                        ? AppStrings.friendsSubtitle
                        : AppStrings.isTurkish
                        ? '$friendCount arkadaş'
                        : '$friendCount friends',
                    style: tt.bodySmall?.copyWith(
                        color: cs.onSurface.withOpacity(0.45)),
                  ),
                ],
              ),
            ),
            if (pendingCount > 0) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('$pendingCount',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 4),
            ],
            Icon(Icons.chevron_right_rounded,
                color: cs.onSurface.withOpacity(0.3), size: 20),
          ],
        ),
      ),
    );
  }
}

// ─── Leaderboard Card ─────────────────────────────────────────────────────────

class _ProfileLeaderboardCard extends StatefulWidget {
  final List<Map<String, dynamic>> board;
  final int friendCount;
  final bool isDark;
  final ColorScheme cs;
  final TextTheme tt;

  const _ProfileLeaderboardCard({
    required this.board,
    required this.friendCount,
    required this.isDark,
    required this.cs,
    required this.tt,
  });

  @override
  State<_ProfileLeaderboardCard> createState() =>
      _ProfileLeaderboardCardState();
}

class _ProfileLeaderboardCardState extends State<_ProfileLeaderboardCard>
    with TickerProviderStateMixin {
  late final AnimationController _podiumCtrl;
  late final AnimationController _shimmerCtrl;
  late List<Animation<double>> _barAnims;
  late List<Animation<double>> _fadeAnims;

  static const _accent = Color(0xFF4FC3F7);
  static const _gold = Color(0xFFFFD700);
  static const _silver = Color(0xFFB0BEC5);
  static const _bronze = Color(0xFFCD7F32);

  static const double _maxBarH = 48.0;
  static const double _podiumRowH = 148.0;

  Color get _onCard => widget.isDark ? Colors.white : widget.cs.onSurface;
  Color get _onCardMid => _onCard.withOpacity(0.55);
  Color get _onCardLow => _onCard.withOpacity(0.3);
  Color get _divCol => _onCard.withOpacity(0.08);

  void _buildAnims() {
    final count = widget.board.take(3).length;
    // DÜZELTME 1: 1. Sıra (1.0), 2. Sıra (0.75), 3. Sıra (0.55)
    final allRatios = [1.0, 0.75, 0.55];
    final allDelays = [0.0, 0.15, 0.25];
    final ratios = allRatios.take(count).toList();

    _barAnims = List.generate(count, (i) {
      final d = allDelays[i];
      return Tween<double>(begin: 0, end: ratios[i]).animate(
        CurvedAnimation(
            parent: _podiumCtrl,
            curve: Interval(d, d + 0.7, curve: Curves.easeOutCubic)),
      );
    });
    _fadeAnims = List.generate(count, (i) {
      final d = allDelays[i];
      return Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(
            parent: _podiumCtrl,
            curve: Interval(d, d + 0.4, curve: Curves.easeOut)),
      );
    });
  }

  @override
  void initState() {
    super.initState();
    _podiumCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1100));
    _shimmerCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2000))
      ..repeat();

    _buildAnims();

    Future.delayed(const Duration(milliseconds: 150),
            () { if (mounted) _podiumCtrl.forward(); });
  }

  @override
  void didUpdateWidget(_ProfileLeaderboardCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.board.length != widget.board.length) {
      _buildAnims();
      _podiumCtrl.reset();
      _podiumCtrl.forward();
    }
  }

  @override
  void dispose() {
    _podiumCtrl.dispose();
    _shimmerCtrl.dispose();
    super.dispose();
  }

  String _weekRange() {
    final now = DateTime.now();
    final start = now.subtract(Duration(days: now.weekday - 1));
    final end = start.add(const Duration(days: 6));
    String f(DateTime d) =>
        '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}';
    return '${f(start)} – ${f(end)}';
  }

  Color _nameColor(String name) {
    const p = [
      Color(0xFF38BDF8), Color(0xFF818CF8), Color(0xFF34D399),
      Color(0xFFFB7185), Color(0xFFFBBF24),
    ];
    return p[name.codeUnitAt(0) % p.length];
  }

  String _fmt(int ml) =>
      ml >= 1000 ? '${(ml / 1000).toStringAsFixed(1)}L' : '${ml}ml';

  Decoration get _cardBg => widget.isDark
      ? BoxDecoration(
    gradient: const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF0A1929), Color(0xFF0D2137), Color(0xFF0A1F35)],
    ),
    borderRadius: BorderRadius.circular(24),
    boxShadow: [
      BoxShadow(
          color: _accent.withOpacity(0.15),
          blurRadius: 32,
          offset: const Offset(0, 8))
    ],
  )
      : BoxDecoration(
    color: widget.cs.surface,
    borderRadius: BorderRadius.circular(24),
    border: Border.all(color: widget.cs.onSurface.withOpacity(0.08)),
    boxShadow: [
      BoxShadow(
          color: Colors.black.withOpacity(0.06),
          blurRadius: 16,
          offset: const Offset(0, 4))
    ],
  );

  @override
  Widget build(BuildContext context) {
    final me = widget.board.firstWhere(
            (e) => e['is_me'] == true,
        orElse: () => {});
    final myRank = me.isNotEmpty ? me['rank'] as int : null;
    final top3 = widget.board.take(3).toList();

    final podiumOrder = top3.length >= 3
        ? [top3[1], top3[0], top3[2]]
        : top3.length == 2
        ? [top3[1], top3[0]]
        : [top3[0]];

    final podiumAnimIdx = podiumOrder.map((e) {
      final rank = e['rank'] as int;
      return rank - 1;
    }).toList();

    return AnimatedBuilder(
      animation: Listenable.merge([_podiumCtrl, _shimmerCtrl]),
      builder: (context, _) {
        return Container(
          decoration: _cardBg,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                // Shimmer (dark only)
                if (widget.isDark)
                  Positioned(
                    top: -60,
                    left: -60 + _shimmerCtrl.value * 420,
                    child: IgnorePointer(
                      child: Transform.rotate(
                        angle: 0.4,
                        child: Container(
                          width: 120,
                          height: 300,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.white.withOpacity(0),
                                Colors.white.withOpacity(0.03),
                                Colors.white.withOpacity(0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                // Dekor daire (dark only)
                if (widget.isDark)
                  Positioned(
                    right: -50, top: -50,
                    child: IgnorePointer(
                      child: Container(
                        width: 180, height: 180,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: _accent.withOpacity(0.06), width: 36),
                        ),
                      ),
                    ),
                  ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [

                      // ── Başlık ────────────────────────────────────
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: _accent.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                  color: _accent.withOpacity(
                                      widget.isDark ? 0.2 : 0.4)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('🏆',
                                    style: TextStyle(fontSize: 11)),
                                const SizedBox(width: 5),
                                Text(
                                  AppStrings.isTurkish
                                      ? 'Bu Hafta'
                                      : 'This Week',
                                  style: TextStyle(
                                    color: _accent,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Text(_weekRange(),
                              style: TextStyle(
                                  color: _onCardLow,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500)),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // ── Podium ─────────────────────────────────────
                      ClipRect(
                          child: SizedBox(
                            height: _podiumRowH,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: List.generate(podiumOrder.length, (i) {
                                final entry = podiumOrder[i];
                                final ai = podiumAnimIdx[i];
                                final barV = _barAnims[ai].value;
                                final effectiveMaxBar = podiumOrder.length == 1
                                    ? _maxBarH * 0.65
                                    : _maxBarH;
                                final barH = (barV * effectiveMaxBar).clamp(0.0, effectiveMaxBar);
                                final fadeV = _fadeAnims[ai].value;
                                final rank = entry['rank'] as int;
                                final isMe = entry['is_me'] as bool;
                                final name = entry['name'] as String;
                                final totalMl = entry['total_ml'] as int;
                                final isFirst = rank == 1;

                                final podiumColor = rank == 1
                                    ? _gold
                                    : rank == 2
                                    ? _silver
                                    : _bronze;
                                final avatarColor =
                                isMe ? _accent : _nameColor(name);
                                final avatarSz = isFirst ? 40.0 : 32.0;
                                final firstName = name.split(' ').first;

                                return Expanded(
                                  child: Opacity(
                                    opacity: fadeV,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.max,
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        // İsim
                                        Text(
                                          firstName.length > 8
                                              ? '${firstName.substring(0, 7)}…'
                                              : firstName,
                                          style: TextStyle(
                                            color: isMe
                                                ? _accent
                                                : _onCardMid,
                                            fontSize: isFirst ? 11 : 10,
                                            fontWeight: isMe || isFirst
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                          ),
                                          textAlign: TextAlign.center,
                                          overflow: TextOverflow.ellipsis,
                                          maxLines: 1,
                                        ),
                                        const SizedBox(height: 2),
                                        // ML
                                        Text(
                                          _fmt(totalMl),
                                          style: TextStyle(
                                              color: isMe
                                                  ? _accent
                                                  : _onCardLow,
                                              fontSize: 9,
                                              fontWeight: FontWeight.w600),
                                        ),
                                        const SizedBox(height: 4),
                                        // Avatar
                                        Container(
                                          width: avatarSz,
                                          height: avatarSz,
                                          decoration: BoxDecoration(
                                            color: avatarColor.withOpacity(0.2),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: isMe
                                                  ? _accent
                                                  : podiumColor,
                                              width: isMe ? 2 : 1.5,
                                            ),
                                            boxShadow: isFirst
                                                ? [
                                              BoxShadow(
                                                  color: podiumColor
                                                      .withOpacity(0.3),
                                                  blurRadius: 10)
                                            ]
                                                : null,
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            name[0].toUpperCase(),
                                            style: TextStyle(
                                              color: avatarColor,
                                              fontWeight: FontWeight.w800,
                                              fontSize: isFirst ? 17 : 13,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        // Madalya
                                        Text(
                                          rank == 1
                                              ? '🥇'
                                              : rank == 2
                                              ? '🥈'
                                              : '🥉',
                                          style: TextStyle(
                                              fontSize: isFirst ? 15 : 12),
                                        ),
                                        const SizedBox(height: 2),
                                        // Podium bloğu
                                        ClipRRect(
                                          borderRadius:
                                          const BorderRadius.vertical(
                                              top: Radius.circular(8)),
                                          child: Container(
                                            height: barH,
                                            margin: const EdgeInsets.symmetric(
                                                horizontal: 4),
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                begin: Alignment.topCenter,
                                                end: Alignment.bottomCenter,
                                                colors: [
                                                  podiumColor.withOpacity(0.45),
                                                  podiumColor.withOpacity(0.12),
                                                ],
                                              ),
                                            ),
                                            // DÜZELTME 2: Flex hatasını önlemek için Stack eklendi
                                            child: Stack(
                                              alignment: Alignment.topCenter,
                                              children: [
                                                Container(
                                                  height: 2,
                                                  color: podiumColor
                                                      .withOpacity(0.85),
                                                ),
                                                Positioned.fill(
                                                  child: Center(
                                                    child: SingleChildScrollView(
                                                      physics: const NeverScrollableScrollPhysics(),
                                                      child: Text(
                                                        '#$rank',
                                                        style: TextStyle(
                                                          color: podiumColor,
                                                          fontWeight: FontWeight.w800,
                                                          fontSize: isFirst ? 13 : 10,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                            ),
                          )), // ClipRect

                      // ── 4.–6. sıra ────────────────────────────────
                      if (widget.board.length > 3) ...[
                        const SizedBox(height: 12),
                        Divider(height: 1, color: _divCol),
                        const SizedBox(height: 10),
                        ...widget.board.skip(3).take(3).map((entry) {
                          final rank = entry['rank'] as int;
                          final isMe = entry['is_me'] as bool;
                          final name = entry['name'] as String;
                          final totalMl = entry['total_ml'] as int;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 28,
                                  child: Text('#$rank',
                                      style: TextStyle(
                                          color: _onCardLow,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700)),
                                ),
                                Container(
                                  width: 26,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    color: _nameColor(name).withOpacity(0.15),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(name[0].toUpperCase(),
                                      style: TextStyle(
                                          color: _nameColor(name),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700)),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    name.split(' ').first,
                                    style: TextStyle(
                                      color: isMe ? _accent : _onCardMid,
                                      fontSize: 12,
                                      fontWeight: isMe
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ),
                                Text(_fmt(totalMl),
                                    style: TextStyle(
                                        color: isMe ? _accent : _onCardLow,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600)),
                              ],
                            ),
                          );
                        }),
                      ],

                      // ── Benim sıram ───────────────────────────────
                      if (myRank != null && myRank > 3) ...[
                        const SizedBox(height: 8),
                        Divider(height: 1, color: _divCol),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Container(
                              width: 34, height: 34,
                              decoration: BoxDecoration(
                                color: _accent.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color: _accent.withOpacity(0.3)),
                              ),
                              alignment: Alignment.center,
                              child: Text('#$myRank',
                                  style: const TextStyle(
                                      color: _accent,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800)),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    AppStrings.isTurkish
                                        ? '${widget.board.length} kişi arasındasın'
                                        : 'Ranked among ${widget.board.length}',
                                    style: TextStyle(
                                        color: _onCard,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    '${me['total_ml']} ml · ${me['goal_days']} ${AppStrings.isTurkish ? 'gün' : 'days'}',
                                    style: TextStyle(
                                        color: _onCardLow, fontSize: 10),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: _accent.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    AppStrings.isTurkish ? 'Tümü' : 'All',
                                    style: const TextStyle(
                                        color: _accent,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700),
                                  ),
                                  const Icon(
                                      Icons.chevron_right_rounded,
                                      color: _accent,
                                      size: 12),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],

                      // ── Arkadaş yok CTA ───────────────────────────
                      if (widget.friendCount == 0) ...[
                        const SizedBox(height: 12),
                        Divider(height: 1, color: _divCol),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Icon(Icons.person_add_alt_1_rounded,
                                size: 13, color: _accent),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                AppStrings.isTurkish
                                    ? 'Arkadaş ekle ve yarışmaya başla!'
                                    : 'Add friends to compete!',
                                style: TextStyle(
                                    color: _onCardLow, fontSize: 11),
                              ),
                            ),
                            Icon(Icons.chevron_right_rounded,
                                size: 13, color: _onCardLow),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─── Profile Header ───────────────────────────────────────────────────────────

class _ProfileHeader extends StatelessWidget {
  final dynamic user;
  final String? username;
  final String? profileCode;
  final ColorScheme cs;
  final TextTheme tt;

  const _ProfileHeader({
    required this.user,
    required this.username,
    required this.profileCode,
    required this.cs,
    required this.tt,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 60, 16, 24),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius:
        const BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.waterBlue.withOpacity(0.8),
                  AppTheme.waterBlueDark,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
              style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  color: Colors.white),
            ),
          ),
          const SizedBox(height: 14),
          Text(user.name,
              style: tt.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700, color: cs.onSurface)),
          if (username != null && username!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('@$username',
                style: tt.bodyMedium?.copyWith(
                    color: AppTheme.waterBlue,
                    fontWeight: FontWeight.w500)),
          ],
          if (profileCode != null) ...[
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () {
                Clipboard.setData(ClipboardData(text: profileCode!));
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(AppStrings.codeCopied),
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(seconds: 2),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  margin: const EdgeInsets.all(16),
                ));
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 18, vertical: 9),
                decoration: BoxDecoration(
                  color: AppTheme.waterBlue.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppTheme.waterBlue.withOpacity(0.25)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(profileCode!,
                        style: tt.bodyLarge?.copyWith(
                          color: AppTheme.waterBlue,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2.5,
                        )),
                    const SizedBox(width: 10),
                    Icon(Icons.copy_rounded,
                        size: 15,
                        color: AppTheme.waterBlue.withOpacity(0.6)),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}