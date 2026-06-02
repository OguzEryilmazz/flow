class WaterLog {
  final String id;
  final int amountMl;
  final DateTime loggedAt;

  const WaterLog({
    required this.id,
    required this.amountMl,
    required this.loggedAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'amountMl': amountMl,
    'loggedAt': loggedAt.toIso8601String(),
  };

  factory WaterLog.fromJson(Map<String, dynamic> json) => WaterLog(
    id: json['id'],
    amountMl: json['amountMl'],
    loggedAt: DateTime.parse(json['loggedAt']),
  );
}