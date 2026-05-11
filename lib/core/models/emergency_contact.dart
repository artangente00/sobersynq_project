class EmergencyContact {
  final String id;
  final String name;
  final String phoneNumber;
  final String customLabel;
  final String email;
  final String fcmToken;
  final bool isSelected;

  EmergencyContact({
    required this.id,
    required this.name,
    required this.phoneNumber,
    this.customLabel = '',
    this.email = '',
    this.fcmToken = '',
    this.isSelected = false,
  });

  EmergencyContact copyWith({
    String? id,
    String? name,
    String? phoneNumber,
    String? customLabel,
    String? email,
    String? fcmToken,
    bool? isSelected,
  }) {
    return EmergencyContact(
      id: id ?? this.id,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      customLabel: customLabel ?? this.customLabel,
      email: email ?? this.email,
      fcmToken: fcmToken ?? this.fcmToken,
      isSelected: isSelected ?? this.isSelected,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phoneNumber': phoneNumber,
      'customLabel': customLabel,
      'email': email,
      'fcmToken': fcmToken,
      'isSelected': isSelected,
    };
  }

  factory EmergencyContact.fromJson(Map<String, dynamic> json) {
    return EmergencyContact(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      phoneNumber: json['phoneNumber'] ?? '',
      customLabel: json['customLabel'] ?? '',
      email: json['email'] ?? '',
      fcmToken: json['fcmToken'] ?? '',
      isSelected: json['isSelected'] ?? false,
    );
  }

  @override
  String toString() {
    return 'EmergencyContact(id: $id, name: $name, phoneNumber: $phoneNumber, customLabel: $customLabel, isSelected: $isSelected)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is EmergencyContact &&
        other.id == id &&
        other.name == name &&
        other.phoneNumber == phoneNumber &&
        other.customLabel == customLabel &&
        other.email == email &&
        other.isSelected == isSelected;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        name.hashCode ^
        phoneNumber.hashCode ^
        customLabel.hashCode ^
        email.hashCode ^
        isSelected.hashCode;
  }
}
