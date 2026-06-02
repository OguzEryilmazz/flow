

class UserModel {
  final String name;
  final String username;
  final int    dailyGoalMl;
  final bool   reminderMorning;
  final bool   reminderNoon;
  final bool   reminderEvening;
  final bool   onboardingDone;
  final String planetType; // 'earth' | 'ice' | 'lava' | 'ocean'

  const UserModel({
    required this.name,
    this.username        = '',
    required this.dailyGoalMl,
    this.reminderMorning = true,
    this.reminderNoon    = true,
    this.reminderEvening = true,
    this.onboardingDone  = false,
    this.planetType      = 'earth',
  });

  UserModel copyWith({
    String? name,
    String? username,
    int?    dailyGoalMl,
    bool?   reminderMorning,
    bool?   reminderNoon,
    bool?   reminderEvening,
    bool?   onboardingDone,
    String? planetType,
  }) {
    return UserModel(
      name:            name            ?? this.name,
      username:        username        ?? this.username,
      dailyGoalMl:     dailyGoalMl     ?? this.dailyGoalMl,
      reminderMorning: reminderMorning ?? this.reminderMorning,
      reminderNoon:    reminderNoon    ?? this.reminderNoon,
      reminderEvening: reminderEvening ?? this.reminderEvening,
      onboardingDone:  onboardingDone  ?? this.onboardingDone,
      planetType:      planetType      ?? this.planetType,
    );
  }

  Map<String, dynamic> toJson() => {
    'name':            name,
    'username':        username,
    'dailyGoalMl':     dailyGoalMl,
    'reminderMorning': reminderMorning,
    'reminderNoon':    reminderNoon,
    'reminderEvening': reminderEvening,
    'onboardingDone':  onboardingDone,
    'planetType':      planetType,
  };

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    name:            json['name']            as String? ?? '',
    username:        json['username']        as String? ?? '',
    dailyGoalMl:     json['dailyGoalMl']     as int?    ?? 2000,
    reminderMorning: json['reminderMorning'] as bool?   ?? true,
    reminderNoon:    json['reminderNoon']    as bool?   ?? true,
    reminderEvening: json['reminderEvening'] as bool?   ?? true,
    onboardingDone:  json['onboardingDone']  as bool?   ?? false,
    planetType:      json['planetType']      as String? ?? 'earth',
  );

  static UserModel get empty => const UserModel(name: '', dailyGoalMl: 2000);
}