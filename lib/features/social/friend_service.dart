import 'package:supabase_flutter/supabase_flutter.dart';

class FriendService {
  final _client = Supabase.instance.client;

  String get _currentUserId => _client.auth.currentUser!.id;

  // ─── Kullanıcı Arama ──────────────────────────────────────────────────────

  Future<Map<String, dynamic>?> findUserByCode(String code) async {
    final user = await _client
        .from('users')
        .select()
        .eq('profile_code', code.toUpperCase())
        .neq('id', _currentUserId)
        .maybeSingle();

    if (user == null) return null;

    // Mevcut arkadaşlık durumunu kontrol et
    final otherId = user['id'] as String;
    final existing = await _client
        .from('friendships')
        .select('id, status, requester_id')
        .or('and(requester_id.eq.$_currentUserId,receiver_id.eq.$otherId),and(requester_id.eq.$otherId,receiver_id.eq.$_currentUserId)')
        .maybeSingle();

    return {
      ...user,
      'friendship_status': existing?['status'],   // null | 'pending' | 'accepted'
      'friendship_id': existing?['id'],
      'is_requester': existing?['requester_id'] == _currentUserId,
    };
  }

  // ─── İstek Gönder ─────────────────────────────────────────────────────────

  Future<void> sendFriendRequest(String receiverId) async {
    final existing = await _client
        .from('friendships')
        .select('id, status')
        .or('and(requester_id.eq.$_currentUserId,receiver_id.eq.$receiverId),and(requester_id.eq.$receiverId,receiver_id.eq.$_currentUserId)')
        .maybeSingle();

    if (existing != null) {
      final status = existing['status'] as String;
      if (status == 'accepted') throw Exception('already_friends');
      if (status == 'pending') throw Exception('already_sent');
    }

    await _client.from('friendships').insert({
      'requester_id': _currentUserId,
      'receiver_id': receiverId,
      'status': 'pending',
    });
  }

  // ─── İstek Kabul / Sil ────────────────────────────────────────────────────

  Future<void> acceptFriendRequest(String friendshipId) async {
    await _client
        .from('friendships')
        .update({'status': 'accepted'}).eq('id', friendshipId);
  }

  Future<void> deleteFriendship(String friendshipId) async {
    await _client.from('friendships').delete().eq('id', friendshipId);
  }

  // ─── Arkadaş Listesi ──────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getFriends() async {
    final me = _currentUserId;

    final sent = await _client
        .from('friendships')
        .select('id, receiver_id')
        .eq('requester_id', me)
        .eq('status', 'accepted');

    final received = await _client
        .from('friendships')
        .select('id, requester_id')
        .eq('receiver_id', me)
        .eq('status', 'accepted');

    final entries = <({String friendshipId, String otherId})>[];

    for (final f in sent as List) {
      final otherId = f['receiver_id'] as String;
      if (otherId == me) continue;
      entries.add((friendshipId: f['id'] as String, otherId: otherId));
    }
    for (final f in received as List) {
      final otherId = f['requester_id'] as String;
      if (otherId == me) continue;
      entries.add((friendshipId: f['id'] as String, otherId: otherId));
    }

    if (entries.isEmpty) return [];

    final otherIds = entries.map((e) => e.otherId).toList();
    final users = await _client
        .from('users')
        .select('id, name, profile_code, avatar_color')
        .inFilter('id', otherIds);

    final userMap = {
      for (final u in users as List) u['id'] as String: u,
    };

    final friends = <Map<String, dynamic>>[];
    for (final e in entries) {
      final user = userMap[e.otherId];
      if (user == null) continue;
      friends.add({
        'friendship_id': e.friendshipId,
        'user_id': e.otherId,
        'name': user['name'],
        'profile_code': user['profile_code'],
        'avatar_color': user['avatar_color'],
      });
    }
    return friends;
  }

  // ─── Gelen Bekleyen İstekler ───────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getPendingRequests() async {
    final me = _currentUserId;

    final result = await _client
        .from('friendships')
        .select('id, requester_id')
        .eq('receiver_id', me)
        .eq('status', 'pending');

    if ((result as List).isEmpty) return [];

    final requesterIds = result.map((f) => f['requester_id'] as String).toList();
    final users = await _client
        .from('users')
        .select('id, name, profile_code, avatar_color')
        .inFilter('id', requesterIds);

    final userMap = {
      for (final u in users as List) u['id'] as String: u,
    };

    return result.map((f) {
      final requesterId = f['requester_id'] as String;
      final user = userMap[requesterId]!;
      return {
        'friendship_id': f['id'],
        'user_id': requesterId,
        'name': user['name'],
        'profile_code': user['profile_code'],
        'avatar_color': user['avatar_color'],
      };
    }).toList();
  }

  // ─── GÖNDERİLEN Bekleyen İstekler ─────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getSentRequests() async {
    final me = _currentUserId;

    final result = await _client
        .from('friendships')
        .select('id, receiver_id, created_at')
        .eq('requester_id', me)
        .eq('status', 'pending');

    if ((result as List).isEmpty) return [];

    final receiverIds = result.map((f) => f['receiver_id'] as String).toList();
    final users = await _client
        .from('users')
        .select('id, name, profile_code, avatar_color')
        .inFilter('id', receiverIds);

    final userMap = {
      for (final u in users as List) u['id'] as String: u,
    };

    return result.map((f) {
      final receiverId = f['receiver_id'] as String;
      final user = userMap[receiverId]!;
      return {
        'friendship_id': f['id'],
        'user_id': receiverId,
        'name': user['name'],
        'profile_code': user['profile_code'],
        'avatar_color': user['avatar_color'],
        'created_at': f['created_at'],
      };
    }).toList();
  }

  // ─── LEADERBOARD ──────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getLeaderboard() async {
    final me = _currentUserId;

    final sentFriends = await _client
        .from('friendships')
        .select('receiver_id')
        .eq('requester_id', me)
        .eq('status', 'accepted');

    final receivedFriends = await _client
        .from('friendships')
        .select('requester_id')
        .eq('receiver_id', me)
        .eq('status', 'accepted');

    final friendIds = <String>[me];
    for (final f in sentFriends as List) {
      friendIds.add(f['receiver_id'] as String);
    }
    for (final f in receivedFriends as List) {
      friendIds.add(f['requester_id'] as String);
    }

    final now = DateTime.now().toUtc();
    final weekday = now.weekday;
    final weekStart = DateTime.utc(now.year, now.month, now.day)
        .subtract(Duration(days: weekday - 1));
    final weekStartStr = weekStart.toIso8601String();

    final logs = await _client
        .from('water_logs')
        .select('user_id, amount_ml, logged_at')
        .inFilter('user_id', friendIds)
        .gte('logged_at', weekStartStr);

    final users = await _client
        .from('users')
        .select('id, name, profile_code, daily_goal_ml, avatar_color')
        .inFilter('id', friendIds);

    final userMap = {
      for (final u in users as List) u['id'] as String: u,
    };

    final dailyMap = <String, Map<String, int>>{};

    for (final log in logs as List) {
      final userId = log['user_id'] as String;
      final date = DateTime.parse(log['logged_at'] as String).toLocal();
      final key =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      dailyMap.putIfAbsent(userId, () => {});
      dailyMap[userId]![key] =
          (dailyMap[userId]![key] ?? 0) + (log['amount_ml'] as int);
    }

    final leaderboard = <Map<String, dynamic>>[];

    for (final uid in friendIds) {
      final userProfile = userMap[uid];
      if (userProfile == null) continue;

      final goalMl = (userProfile['daily_goal_ml'] as int?) ?? 2000;
      final daily = dailyMap[uid] ?? {};
      final totalMl = daily.values.fold(0, (a, b) => a + b);
      final goalDays = daily.values.where((ml) => ml >= goalMl).length;
      final score = goalDays * 100 + (totalMl ~/ 100);

      leaderboard.add({
        'user_id': uid,
        'name': userProfile['name'],
        'profile_code': userProfile['profile_code'],
        'avatar_color': userProfile['avatar_color'],
        'daily_goal_ml': goalMl,
        'total_ml': totalMl,
        'goal_days': goalDays,
        'score': score,
        'is_me': uid == me,
      });
    }

    leaderboard.sort((a, b) => (b['score'] as int).compareTo(a['score'] as int));

    for (var i = 0; i < leaderboard.length; i++) {
      leaderboard[i]['rank'] = i + 1;
    }

    return leaderboard;
  }
}