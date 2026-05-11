// lib/models/waitlist_data.dart
enum DatingInterest {
  dating,
  recovery,
  both;

  String get displayName {
    switch (this) {
      case DatingInterest.dating:
        return 'Sober Dating';
      case DatingInterest.recovery:
        return 'Raw Recovery';
      case DatingInterest.both:
        return 'Both';
    }
  }
}

class WaitlistData {
  final String state;
  final String city;
  final DatingInterest interest;
  final DateTime timestamp;
  final String? referralCode;

  WaitlistData({
    required this.state,
    required this.city,
    required this.interest,
    required this.timestamp,
    this.referralCode,
  });

  Map<String, dynamic> toJson() {
    return {
      'state': state,
      'city': city,
      'interest': interest.name,
      'timestamp': timestamp.toIso8601String(),
      'referralCode': referralCode,
    };
  }

  factory WaitlistData.fromJson(Map<String, dynamic> json) {
    return WaitlistData(
      state: json['state'],
      city: json['city'],
      interest: DatingInterest.values.firstWhere(
        (e) => e.name == json['interest'],
      ),
      timestamp: DateTime.parse(json['timestamp']),
      referralCode: json['referralCode'],
    );
  }
}
