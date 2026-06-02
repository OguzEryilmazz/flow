  import 'package:flutter_riverpod/flutter_riverpod.dart';
  import 'friend_service.dart';

  final friendServiceProvider = Provider<FriendService>((ref) => FriendService());

  // Arkadaş listesi
  final friendsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
    return ref.read(friendServiceProvider).getFriends();
  });

  // Gelen bekleyen istekler
  final pendingRequestsProvider =
  FutureProvider<List<Map<String, dynamic>>>((ref) async {
    return ref.read(friendServiceProvider).getPendingRequests();
  });

  // Gönderilen bekleyen istekler (YENİ)
  final sentRequestsProvider =
  FutureProvider<List<Map<String, dynamic>>>((ref) async {
    return ref.read(friendServiceProvider).getSentRequests();
  });

  // Haftalık leaderboard (YENİ)
  final leaderboardProvider =
  FutureProvider<List<Map<String, dynamic>>>((ref) async {
    return ref.read(friendServiceProvider).getLeaderboard();
  });