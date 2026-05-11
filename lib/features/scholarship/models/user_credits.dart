class UserCredits {
  final bool isActive;
  final DateTime? expiresAt;
  final int activeHours;

  const UserCredits({
    required this.isActive,
    required this.expiresAt,
    required this.activeHours,
  });

  factory UserCredits.fromJson(Map<String, dynamic> json) {
    final expiresAt = _asDateTime(json['expiresAt']);
    return UserCredits(
      isActive: json['isActive'] == true,
      expiresAt: expiresAt,
      activeHours: _asInt(json['activeHours']),
    );
  }

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is double) return value.round();
    return int.tryParse((value ?? '').toString()) ?? 0;
  }

  static DateTime? _asDateTime(Object? value) {
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    try {
      final ms = (value as dynamic).millisecondsSinceEpoch as int?;
      if (ms != null) return DateTime.fromMillisecondsSinceEpoch(ms);
    } catch (_) {}
    return null;
  }
}
