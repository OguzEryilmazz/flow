
import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileService {
  final _client = Supabase.instance.client;

  String _generateProfileCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rand  = Random.secure();
    return 'FLOW-' + List.generate(4, (_) => chars[rand.nextInt(chars.length)]).join();
  }

  Future<String> _generateUniqueUsername(String name) async {
    final base = name
        .toLowerCase()
        .replaceAll('ğ', 'g').replaceAll('ü', 'u').replaceAll('ş', 's')
        .replaceAll('ı', 'i').replaceAll('ö', 'o').replaceAll('ç', 'c')
        .replaceAll(RegExp(r'[^a-z0-9]'), '');

    String candidate = base.isEmpty ? 'user' : base;
    int suffix = 1;
    while (true) {
      final existing = await _client
          .from('users')
          .select('username')
          .eq('username', candidate)
          .maybeSingle();
      if (existing == null) return candidate;
      candidate = '$base$suffix';
      suffix++;
    }
  }

  Future<void> createProfile({
    required String userId,
    required String email,
    required String name,
    int    dailyGoalMl  = 2000,
    String avatarColor  = '#4A90D9',
    String planetType   = 'earth',   // ← YENİ
  }) async {
    String profileCode;
    bool isUnique = false;
    do {
      profileCode = _generateProfileCode();
      final existing = await _client
          .from('users')
          .select('profile_code')
          .eq('profile_code', profileCode)
          .maybeSingle();
      isUnique = existing == null;
    } while (!isUnique);

    final username = await _generateUniqueUsername(name);

    await _client.from('users').insert({
      'id':           userId,
      'email':        email,
      'name':         name,
      'username':     username,
      'daily_goal_ml': dailyGoalMl,
      'profile_code': profileCode,
      'avatar_color': avatarColor,
      'planet_type':  planetType,   // ← YENİ
    });
  }

  Future<Map<String, dynamic>?> getProfile(String userId) async {
    return await _client
        .from('users')
        .select()
        .eq('id', userId)
        .maybeSingle();
  }

  Future<Map<String, dynamic>?> searchByUsername(String username) async {
    return await _client
        .from('users')
        .select('id, name, username, profile_code, avatar_color')
        .eq('username', username.toLowerCase().trim())
        .maybeSingle();
  }

  Future<bool> updateUsername(String userId, String newUsername) async {
    final clean = newUsername.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]'), '');
    final existing = await _client
        .from('users')
        .select('id')
        .eq('username', clean)
        .maybeSingle();
    if (existing != null) return false;
    await _client.from('users').update({'username': clean}).eq('id', userId);
    return true;
  }

  Future<void> updateGoal(String userId, int goalMl) async {
    await _client
        .from('users')
        .update({'daily_goal_ml': goalMl})
        .eq('id', userId);
  }

  Future<void> updatePlanetType(String userId, String planetType) async {
    await _client
        .from('users')
        .update({'planet_type': planetType})
        .eq('id', userId);
  }
}