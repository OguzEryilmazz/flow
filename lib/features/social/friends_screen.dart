import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/language_provider.dart';
import '../../core/theme.dart';
import '../../core/app_strings.dart';
import 'friend_profile_screen.dart';
import 'friend_provider.dart';
import 'friend_service.dart';

class FriendsScreen extends ConsumerStatefulWidget {
  const FriendsScreen({super.key});

  @override
  ConsumerState<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends ConsumerState<FriendsScreen> {
  final TextEditingController _codeController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  bool _isSearching = false;
  bool _isSending = false;
  Map<String, dynamic>? _foundUser;
  String? _searchError;

  @override
  void dispose() {
    _codeController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  // ─── Actions ──────────────────────────────────────────────────────────────

  Future<void> _searchUser() async {
    _searchFocusNode.unfocus();
    final code = _codeController.text.trim();
    if (code.isEmpty) return;
    setState(() {
      _isSearching = true;
      _foundUser = null;
      _searchError = null;
    });
    try {
      final user = await FriendService().findUserByCode(code);
      setState(() {
        _foundUser = user;
        _searchError = user == null ? AppStrings.userNotFound : null;
      });
    } catch (e) {
      setState(() => _searchError = AppStrings.errorOccurred);
    } finally {
      setState(() => _isSearching = false);
    }
  }

  Future<void> _sendRequest(String userId) async {
    setState(() => _isSending = true);
    try {
      await FriendService().sendFriendRequest(userId);
      setState(() {
        if (_foundUser != null) {
          _foundUser = {
            ..._foundUser!,
            'friendship_status': 'pending',
            'is_requester': true,
          };
        }
      });
      _showSnack(AppStrings.requestSent, success: true);
      ref.invalidate(pendingRequestsProvider);
      ref.invalidate(sentRequestsProvider);
    } catch (e) {
      final msg = e.toString();
      if (msg.contains('already_friends')) {
        _showSnack(
          AppStrings.isTurkish ? 'Zaten arkadaşsınız' : 'Already friends',
        );
      } else if (msg.contains('already_sent')) {
        _showSnack(
          AppStrings.isTurkish
              ? 'İstek zaten gönderildi'
              : 'Request already sent',
        );
      } else {
        _showSnack('${AppStrings.errorOccurred}: $e');
      }
    } finally {
      setState(() => _isSending = false);
    }
  }

  Future<void> _cancelSentRequest(String friendshipId) async {
    await FriendService().deleteFriendship(friendshipId);
    ref.invalidate(sentRequestsProvider);
  }

  Future<void> _acceptRequest(String friendshipId) async {
    await FriendService().acceptFriendRequest(friendshipId);
    ref.invalidate(pendingRequestsProvider);
    ref.invalidate(friendsProvider);
    ref.invalidate(leaderboardProvider);
  }

  Future<void> _deleteRequest(String friendshipId) async {
    await FriendService().deleteFriendship(friendshipId);
    ref.invalidate(pendingRequestsProvider);
  }

  Future<void> _removeFriend(String friendshipId) async {
    await FriendService().deleteFriendship(friendshipId);
    ref.invalidate(friendsProvider);
    ref.invalidate(leaderboardProvider);
  }

  void _showSnack(String msg, {bool success = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: success
            ? const Color(0xFF2DD4BF)
            : AppTheme.waterBlueDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _openAddFriendSheet() {
    setState(() {
      _foundUser = null;
      _searchError = null;
      _codeController.clear();
    });
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddFriendSheet(
        codeController: _codeController,
        searchFocusNode: _searchFocusNode,
        isSearching: _isSearching,
        isSending: _isSending,
        foundUser: _foundUser,
        searchError: _searchError,
        onSearch: _searchUser,
        onSend: _sendRequest,
        onStateChange: (fn) => setState(fn),
        getFoundUser: () => _foundUser,
        getSearchError: () => _searchError,
        getIsSearching: () => _isSearching,
        getIsSending: () => _isSending,
      ),
    );
  }

  void _openRequestsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _RequestsSheet(
        onAccept: _acceptRequest,
        onDelete: _deleteRequest,
        onCancel: _cancelSentRequest,
      ),
    );
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    ref.watch(languageProvider);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final pendingAsync = ref.watch(pendingRequestsProvider);
    final sentAsync = ref.watch(sentRequestsProvider);
    final incomingCount = pendingAsync.valueOrNull?.length ?? 0;
    final sentCount = sentAsync.valueOrNull?.length ?? 0;
    final totalBadge = incomingCount + sentCount;

    return Scaffold(
      backgroundColor: cs.background,
      floatingActionButton: _buildFAB(),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            _buildAppBar(cs, tt, totalBadge),
            _buildLeaderboardSection(cs, tt),
            _buildFriendsSection(cs, tt),
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    );
  }

  // ─── AppBar ───────────────────────────────────────────────────────────────

  Widget _buildAppBar(ColorScheme cs, TextTheme tt, int badgeCount) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 12, 0),
        child: Row(
          children: [
            IconButton(
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: cs.onBackground,
                size: 20,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            Expanded(
              child: Text(
                AppStrings.friendsTitle,
                style: tt.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                  color: cs.onBackground,
                ),
              ),
            ),
            GestureDetector(
              onTap: _openRequestsSheet,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: cs.surface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.notifications_outlined,
                      color: badgeCount > 0
                          ? AppTheme.waterBlue
                          : cs.onSurface.withOpacity(0.4),
                      size: 22,
                    ),
                  ),
                  if (badgeCount > 0)
                    Positioned(
                      right: -4,
                      top: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF5C5C),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Theme.of(context).scaffoldBackgroundColor,
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          '$badgeCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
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

  // ─── FAB ──────────────────────────────────────────────────────────────────

  Widget _buildFAB() {
    return FloatingActionButton.extended(
      onPressed: _openAddFriendSheet,
      backgroundColor: AppTheme.waterBlue,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      icon: const Icon(
        Icons.person_add_alt_1_rounded,
        color: Colors.white,
        size: 20,
      ),
      label: Text(
        AppStrings.addFriend,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ),
      ),
    );
  }

  // ─── Leaderboard Section ──────────────────────────────────────────────────

  Widget _buildLeaderboardSection(ColorScheme cs, TextTheme tt) {
    final leaderAsync = ref.watch(leaderboardProvider);
    return leaderAsync.when(
      loading: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
      error: (_, __) => const SliverToBoxAdapter(child: SizedBox.shrink()),
      data: (board) {
        if (board.isEmpty) {
          return const SliverToBoxAdapter(child: SizedBox.shrink());
        }
        return SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _WeeklyLeaderboardCard(board: board),
              ),
            ],
          ),
        );
      },
    );
  }

  // ─── Friends Section ──────────────────────────────────────────────────────

  Widget _buildFriendsSection(ColorScheme cs, TextTheme tt) {
    final friendsAsync = ref.watch(friendsProvider);
    return friendsAsync.when(
      loading: () => const SliverToBoxAdapter(
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            '${AppStrings.errorOccurred}: $e',
            style: const TextStyle(color: Colors.red),
          ),
        ),
      ),
      data: (friends) => friends.isEmpty
          ? SliverToBoxAdapter(child: _buildEmptyFriends(cs, tt))
          : _buildFriendsList(friends, cs, tt),
    );
  }

  Widget _buildEmptyFriends(ColorScheme cs, TextTheme tt) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 48, 40, 24),
      child: Column(
        children: [
          const Text('👋', style: TextStyle(fontSize: 52)),
          const SizedBox(height: 16),
          Text(
            AppStrings.noFriends,
            style: tt.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: cs.onBackground,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.shareCode,
            style: tt.bodySmall?.copyWith(
              color: cs.onSurface.withOpacity(0.45),
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildFriendsList(
    List<Map<String, dynamic>> friends,
    ColorScheme cs,
    TextTheme tt,
  ) {
    return SliverList(
      delegate: SliverChildBuilderDelegate((ctx, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
            child: _sectionTitle(
              '👥',
              '${AppStrings.myFriends} (${friends.length})',
              cs,
              tt,
            ),
          );
        }
        final friend = friends[i - 1];
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: _buildFriendTile(friend, cs, tt),
        );
      }, childCount: friends.length + 1),
    );
  }

  Widget _buildFriendTile(
    Map<String, dynamic> friend,
    ColorScheme cs,
    TextTheme tt,
  ) {
    final color = _nameColor(friend['name']);
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => FriendProfileScreen(
            userId: friend['user_id'] as String,
            name: friend['name'] as String,
          ),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                (friend['name'] as String)[0].toUpperCase(),
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    friend['name'],
                    style: tt.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '#${friend['profile_code']}',
                    style: tt.bodySmall?.copyWith(
                      color: cs.onSurface.withOpacity(0.4),
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: cs.onSurface.withOpacity(0.2),
              size: 22,
            ),
            IconButton(
              icon: Icon(
                Icons.person_remove_outlined,
                color: cs.onSurface.withOpacity(0.25),
                size: 20,
              ),
              onPressed: () => _showRemoveDialog(friend, cs, tt),
            ),
          ],
        ),
      ),
    );
  }

  void _showRemoveDialog(
    Map<String, dynamic> friend,
    ColorScheme cs,
    TextTheme tt,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(AppStrings.removeFriendTitle),
        content: Text(AppStrings.removeFriendBody(friend['name'])),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppStrings.cancel2),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _removeFriend(friend['friendship_id']);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(AppStrings.remove),
          ),
        ],
      ),
    );
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────

  Widget _sectionTitle(
    String emoji,
    String label,
    ColorScheme cs,
    TextTheme tt,
  ) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(width: 8),
        Text(
          label,
          style: tt.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: cs.onBackground,
          ),
        ),
      ],
    );
  }

  Color _nameColor(String name) {
    const palette = [
      Color(0xFF38BDF8),
      Color(0xFF818CF8),
      Color(0xFF34D399),
      Color(0xFFFB7185),
      Color(0xFFFBBF24),
    ];
    return palette[name.codeUnitAt(0) % palette.length];
  }
}

// ─── Weekly Leaderboard Card — Özgün Tasarım ─────────────────────────────────

class _WeeklyLeaderboardCard extends StatelessWidget {
  final List<Map<String, dynamic>> board;

  const _WeeklyLeaderboardCard({required this.board});

  String _weekRange() {
    final now = DateTime.now();
    final start = now.subtract(Duration(days: now.weekday - 1));
    final end = start.add(const Duration(days: 6));
    fmt(DateTime d) =>
        '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}';
    return '${fmt(start)} – ${fmt(end)}';
  }

  Color _nameColor(String name) {
    const palette = [
      Color(0xFF38BDF8),
      Color(0xFF818CF8),
      Color(0xFF34D399),
      Color(0xFFFB7185),
      Color(0xFFFBBF24),
    ];
    return palette[name.codeUnitAt(0) % palette.length];
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final cardBg = isDark ? const Color(0xFF0A1929) : const Color(0xFFF0F7FF);
    final accent = const Color(0xFF4FC3F7);
    final textHigh = isDark ? Colors.white : Colors.black87;
    final textMid = isDark ? Colors.white.withOpacity(0.55) : Colors.black54;
    final textLow = isDark ? Colors.white.withOpacity(0.3) : Colors.black38;
    final borderColor = isDark ? accent.withOpacity(0.07) : accent.withOpacity(0.2);

    final me = board.firstWhere((e) => e['is_me'] == true, orElse: () => {});
    final myRank = me.isNotEmpty ? me['rank'] as int : null;

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(24),
        border: isDark ? null : Border.all(color: accent.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: accent.withOpacity(isDark ? 0.08 : 0.12),
            blurRadius: 24,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            if (isDark) ...[
              Positioned(
                right: -40, top: -40,
                child: Container(
                  width: 200, height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: accent.withOpacity(0.07), width: 40),
                  ),
                ),
              ),
              Positioned(
                left: -20, bottom: -30,
                child: Container(
                  width: 120, height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: accent.withOpacity(0.05), width: 24),
                  ),
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: accent.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('🏆', style: TextStyle(fontSize: 12)),
                            const SizedBox(width: 5),
                            Text(
                              AppStrings.isTurkish ? 'Bu Hafta' : 'This Week',
                              style: TextStyle(
                                color: accent,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Text(
                        _weekRange(),
                        style: TextStyle(color: textLow, fontSize: 11, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 88,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: board.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (_, i) {
                        final entry = board[i];
                        final rank = entry['rank'] as int;
                        final isMe = entry['is_me'] as bool;
                        final name = entry['name'] as String;
                        final totalMl = entry['total_ml'] as int;
                        final color = isMe ? accent : _nameColor(name);
                        final medal = rank == 1 ? '🥇' : rank == 2 ? '🥈' : rank == 3 ? '🥉' : null;

                        return _PlayerCard(
                          name: name,
                          totalMl: totalMl,
                          rank: rank,
                          isMe: isMe,
                          color: color,
                          medal: medal,
                          accent: accent,
                          isDark: isDark,
                          textHigh: textHigh,
                          textMid: textMid,
                        );
                      },
                    ),
                  ),
                  if (myRank != null) ...[
                    const SizedBox(height: 16),
                    Divider(height: 1, color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.08)),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Container(
                          width: 36, height: 36,
                          decoration: BoxDecoration(
                            color: accent.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: Text('#$myRank',
                              style: TextStyle(color: accent, fontSize: 13, fontWeight: FontWeight.w800)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppStrings.isTurkish
                                    ? '${board.length} kişi arasındasın'
                                    : 'Among ${board.length} players',
                                style: TextStyle(color: textHigh, fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                              Text(
                                '${me['total_ml']} ml  ·  ${me['goal_days']} ${AppStrings.isTurkish ? 'gün' : 'days'}',
                                style: TextStyle(color: textLow, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white.withOpacity(0.06) : Colors.black.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            AppStrings.isTurkish ? '↺ Pzt' : '↺ Mon',
                            style: TextStyle(color: textLow, fontSize: 10, fontWeight: FontWeight.w600),
                          ),
                        ),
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
  }
}

class _PlayerCard extends StatelessWidget {
  final String name;
  final int totalMl;
  final int rank;
  final bool isMe;
  final Color color;
  final String? medal;
  final Color accent;
  final bool isDark;
  final Color textHigh;
  final Color textMid;

  const _PlayerCard({
    required this.name,
    required this.totalMl,
    required this.rank,
    required this.isMe,
    required this.color,
    required this.medal,
    required this.accent,
    required this.isDark,
    required this.textHigh,
    required this.textMid
  });

  @override
  Widget build(BuildContext context) {
    final firstName = name.split(' ').first;
    final initial = name[0].toUpperCase();

    return Container(
      width: 72,
      decoration: BoxDecoration(
        color: isMe ? color.withOpacity(0.15) : (isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.04)),
        borderRadius: BorderRadius.circular(16),
        border: isMe
            ? Border.all(color: accent.withOpacity(0.5), width: 1.5)
            : Border.all(color: isDark ? Colors.white.withOpacity(0.06) : Colors.black.withOpacity(0.08)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Avatar veya medal
          Stack(
            alignment: Alignment.topRight,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: color.withOpacity(isMe ? 0.25 : 0.18),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  initial,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
              if (medal != null)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Text(medal!, style: const TextStyle(fontSize: 12)),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            firstName.length > 7 ? '${firstName.substring(0, 6)}…' : firstName,
            style: TextStyle(
              color: isMe ? textHigh : textMid,
              fontSize: 10,
              fontWeight: isMe ? FontWeight.w700 : FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            _formatMl(totalMl),
            style: TextStyle(
              color: isMe ? accent : textMid.withOpacity(0.6),
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  String _formatMl(int ml) {
    if (ml >= 1000) {
      return '${(ml / 1000).toStringAsFixed(1)}L';
    }
    return '${ml}ml';
  }
}

// ─── Add Friend Bottom Sheet ──────────────────────────────────────────────────

class _AddFriendSheet extends StatefulWidget {
  final TextEditingController codeController;
  final FocusNode searchFocusNode;
  final bool isSearching;
  final bool isSending;
  final Map<String, dynamic>? foundUser;
  final String? searchError;
  final VoidCallback onSearch;
  final Function(String) onSend;
  final Function(void Function()) onStateChange;
  final Map<String, dynamic>? Function() getFoundUser;
  final String? Function() getSearchError;
  final bool Function() getIsSearching;
  final bool Function() getIsSending;

  const _AddFriendSheet({
    required this.codeController,
    required this.searchFocusNode,
    required this.isSearching,
    required this.isSending,
    required this.foundUser,
    required this.searchError,
    required this.onSearch,
    required this.onSend,
    required this.onStateChange,
    required this.getFoundUser,
    required this.getSearchError,
    required this.getIsSearching,
    required this.getIsSending,
  });

  @override
  State<_AddFriendSheet> createState() => _AddFriendSheetState();
}

class _AddFriendSheetState extends State<_AddFriendSheet> {
  bool _isSearching = false;
  bool _isSending = false;
  Map<String, dynamic>? _foundUser;
  String? _searchError;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) widget.searchFocusNode.requestFocus();
    });
  }

  Future<void> _doSearch() async {
    widget.searchFocusNode.unfocus();
    final code = widget.codeController.text.trim();
    if (code.isEmpty) return;
    setState(() {
      _isSearching = true;
      _foundUser = null;
      _searchError = null;
    });
    try {
      final user = await FriendService().findUserByCode(code);
      setState(() {
        _foundUser = user;
        _searchError = user == null ? AppStrings.userNotFound : null;
      });
    } catch (e) {
      setState(() => _searchError = AppStrings.errorOccurred);
    } finally {
      setState(() => _isSearching = false);
    }
  }

  Future<void> _doSend(String userId) async {
    setState(() => _isSending = true);
    try {
      await FriendService().sendFriendRequest(userId);
      setState(() {
        if (_foundUser != null) {
          _foundUser = {
            ..._foundUser!,
            'friendship_status': 'pending',
            'is_requester': true,
          };
        }
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppStrings.isTurkish ? 'İstek gönderildi!' : 'Request sent!',
            ),
            backgroundColor: AppTheme.waterBlue,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    } catch (e) {
      final msg = e.toString();
      String text;
      if (msg.contains('already_friends')) {
        text = AppStrings.isTurkish ? 'Zaten arkadaşsınız' : 'Already friends';
      } else if (msg.contains('already_sent')) {
        text = AppStrings.isTurkish
            ? 'İstek zaten gönderildi'
            : 'Request already sent';
      } else {
        text = 'Hata: $e';
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(text),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: cs.onSurface.withOpacity(0.12),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Text('🔍', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 10),
              Text(
                AppStrings.isTurkish ? 'Arkadaş Ekle' : 'Add a Friend',
                style: tt.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            AppStrings.isTurkish
                ? 'Arkadaşının FLOW kodunu gir'
                : "Enter your friend's FLOW code",
            style: tt.bodySmall?.copyWith(
              color: cs.onSurface.withOpacity(0.45),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: TextField(
                    controller: widget.codeController,
                    focusNode: widget.searchFocusNode,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _doSearch(),
                    style: TextStyle(
                      color: cs.onSurface,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 2,
                      fontSize: 15,
                    ),
                    decoration: InputDecoration(
                      hintText: 'FLOW-XXXX',
                      hintStyle: TextStyle(
                        color: cs.onSurface.withOpacity(0.3),
                        letterSpacing: 0,
                        fontWeight: FontWeight.normal,
                        fontSize: 14,
                      ),
                      prefixIcon: const Icon(
                        Icons.tag_rounded,
                        color: AppTheme.waterBlue,
                        size: 18,
                      ),
                      filled: true,
                      fillColor: cs.onSurface.withOpacity(0.05),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: AppTheme.waterBlue.withOpacity(0.5),
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 50,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSearching ? null : _doSearch,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.waterBlue,
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: _isSearching
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(
                          Icons.search_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                ),
              ),
            ],
          ),
          if (_searchError != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: Colors.red,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      _searchError!,
                      style: const TextStyle(color: Colors.red, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_foundUser != null) ...[
            const SizedBox(height: 14),
            _buildFoundCard(_foundUser!, cs, tt),
          ],
        ],
      ),
    );
  }

  Widget _buildFoundCard(
    Map<String, dynamic> user,
    ColorScheme cs,
    TextTheme tt,
  ) {
    final status = user['friendship_status'] as String?;
    final isRequester = user['is_requester'] as bool? ?? false;
    final name = user['name'] as String;
    const color = AppTheme.waterBlue;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.waterBlue.withOpacity(0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.waterBlue.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              name[0].toUpperCase(),
              style: const TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: tt.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '#${user['profile_code']}',
                  style: tt.bodySmall?.copyWith(
                    color: AppTheme.waterBlue.withOpacity(0.7),
                    letterSpacing: 1,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (status == 'accepted')
            _badge(
              AppStrings.isTurkish ? '✓ Arkadaş' : '✓ Friends',
              Colors.green,
            )
          else if (status == 'pending' && isRequester)
            _badge(
              AppStrings.isTurkish ? 'İstek Gönderildi' : 'Sent',
              AppTheme.waterBlue,
            )
          else if (status == 'pending' && !isRequester)
            _badge(
              AppStrings.isTurkish ? 'Sana İstek Attı' : 'Wants to connect',
              Colors.orange,
            )
          else
            ElevatedButton(
              onPressed: _isSending
                  ? null
                  : () => _doSend(user['id'] as String),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.waterBlue,
                minimumSize: const Size(0, 38),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
              child: _isSending
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      AppStrings.addFriend,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
        ],
      ),
    );
  }

  Widget _badge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}

// ─── Requests Bottom Sheet ────────────────────────────────────────────────────

class _RequestsSheet extends ConsumerWidget {
  final Function(String) onAccept;
  final Function(String) onDelete;
  final Function(String) onCancel;

  const _RequestsSheet({
    required this.onAccept,
    required this.onDelete,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final pendingAsync = ref.watch(pendingRequestsProvider);
    final sentAsync = ref.watch(sentRequestsProvider);

    final incoming = pendingAsync.valueOrNull ?? [];
    final sent = sentAsync.valueOrNull ?? [];

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: cs.onSurface.withOpacity(0.12),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Text('🔔', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 10),
              Text(
                AppStrings.requests,
                style: tt.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (incoming.isEmpty && sent.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Column(
                  children: [
                    const Text('📭', style: TextStyle(fontSize: 40)),
                    const SizedBox(height: 12),
                    Text(
                      AppStrings.noPendingRequests,
                      style: tt.bodyMedium?.copyWith(
                        color: cs.onSurface.withOpacity(0.4),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.55,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (incoming.isNotEmpty) ...[
                      _sectionLabel(
                        AppStrings.isTurkish
                            ? '📩 Gelen İstekler'
                            : '📩 Incoming',
                        Colors.green,
                        tt,
                      ),
                      const SizedBox(height: 8),
                      ...incoming.map(
                        (r) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _IncomingTile(
                            request: r,
                            onAccept: () {
                              onAccept(r['friendship_id']);
                              Navigator.pop(context);
                            },
                            onDelete: () => onDelete(r['friendship_id']),
                          ),
                        ),
                      ),
                      if (sent.isNotEmpty) const SizedBox(height: 12),
                    ],
                    if (sent.isNotEmpty) ...[
                      _sectionLabel(
                        AppStrings.isTurkish ? '📤 Gönderilenler' : '📤 Sent',
                        AppTheme.waterBlue,
                        tt,
                      ),
                      const SizedBox(height: 8),
                      ...sent.map(
                        (r) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _SentTile(
                            request: r,
                            onCancel: () => onCancel(r['friendship_id']),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String label, Color color, TextTheme tt) {
    return Text(
      label,
      style: tt.labelMedium?.copyWith(
        color: color,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _IncomingTile extends StatelessWidget {
  final Map<String, dynamic> request;
  final VoidCallback onAccept;
  final VoidCallback onDelete;

  const _IncomingTile({
    required this.request,
    required this.onAccept,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final name = request['name'] as String;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: cs.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.green.withOpacity(0.15)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              name[0].toUpperCase(),
              style: const TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: tt.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface,
                  ),
                ),
                Text(
                  '#${request['profile_code']}',
                  style: tt.bodySmall?.copyWith(
                    color: cs.onSurface.withOpacity(0.4),
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _btn(
            Icons.close_rounded,
            Colors.red,
            Colors.red.withOpacity(0.08),
            onDelete,
          ),
          const SizedBox(width: 8),
          _btn(Icons.check_rounded, Colors.white, AppTheme.waterBlue, onAccept),
        ],
      ),
    );
  }

  Widget _btn(IconData icon, Color iconColor, Color bg, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Icon(icon, color: iconColor, size: 18),
      ),
    );
  }
}

class _SentTile extends StatelessWidget {
  final Map<String, dynamic> request;
  final VoidCallback onCancel;

  const _SentTile({required this.request, required this.onCancel});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final name = request['name'] as String;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: cs.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.waterBlue.withOpacity(0.12)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppTheme.waterBlue.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              name[0].toUpperCase(),
              style: const TextStyle(
                color: AppTheme.waterBlue,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: tt.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface,
                  ),
                ),
                Text(
                  '#${request['profile_code']}',
                  style: tt.bodySmall?.copyWith(
                    color: cs.onSurface.withOpacity(0.4),
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  AppStrings.isTurkish
                      ? 'Yanıt bekleniyor...'
                      : 'Awaiting reply...',
                  style: tt.labelSmall?.copyWith(
                    color: cs.onSurface.withOpacity(0.3),
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onCancel,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                AppStrings.isTurkish ? 'İptal' : 'Cancel',
                style: const TextStyle(
                  color: Colors.red,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
