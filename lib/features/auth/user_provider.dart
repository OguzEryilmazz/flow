import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/user_model.dart';
import '../../data/services/storage_service.dart';

class UserNotifier extends StateNotifier<UserModel> {
  // _load() KALDIRILDI — Splash zaten Supabase'den çekip updateUser yapıyor.
  // _load() burada çalışsaydı eski/boş storage verisi Splash'ın yazdığının
  // üzerine yazabilirdi (race condition).
  UserNotifier() : super(StorageService.getUser() ?? UserModel.empty);


  Future<void> updateUser(UserModel user) async {
    state = user;
    await StorageService.saveUser(user);
  }

  Future<void> setName(String name) async {
    await updateUser(state.copyWith(name: name));
  }

  Future<void> setUsername(String username) async {
    await updateUser(state.copyWith(username: username));
  }

  Future<void> setDailyGoal(int ml) async {
    await updateUser(state.copyWith(dailyGoalMl: ml));
  }

  Future<void> setReminders({
    bool? morning,
    bool? noon,
    bool? evening,
  }) async {
    await updateUser(state.copyWith(
      reminderMorning: morning,
      reminderNoon: noon,
      reminderEvening: evening,
    ));
  }

  Future<void> completeOnboarding() async {
    await updateUser(state.copyWith(onboardingDone: true));
    await StorageService.setOnboardingDone();
  }

  Future<void> clearUser() async {
    state = UserModel.empty;
    await StorageService.saveUser(UserModel.empty);
  }
}

final userProvider = StateNotifierProvider<UserNotifier, UserModel>((ref) {
  return UserNotifier();
});