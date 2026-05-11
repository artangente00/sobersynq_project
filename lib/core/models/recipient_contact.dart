// lib/core/models/recipient_contact.dart
import 'package:cloud_firestore/cloud_firestore.dart';

/// Fixed roles used by AC 5.3
const kRecipientRoles = <String>['judge', 'po', 'sponsor', 'counselor'];

class RecipientContact {
  final String id; // usually same as role (doc id)
  final String role; // 'judge' | 'po' | 'sponsor' | 'counselor'
  final String name;
  final String email;
  final String phone; // optional
  final DateTime updatedAt;

  const RecipientContact({
    required this.id,
    required this.role,
    required this.name,
    required this.email,
    this.phone = '',
    required this.updatedAt,
  });

  RecipientContact copyWith({
    String? id,
    String? role,
    String? name,
    String? email,
    String? phone,
    DateTime? updatedAt,
  }) {
    return RecipientContact(
      id: id ?? this.id,
      role: role ?? this.role,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // ---------- Serialization ----------

  Map<String, dynamic> toMap() => {
    'role': role,
    'name': name,
    'email': email,
    'phone': phone,
    'updatedAt': Timestamp.fromDate(updatedAt),
  };

  factory RecipientContact.fromMap(String id, Map<String, dynamic> m) {
    return RecipientContact(
      id: id,
      role: (m['role'] ?? '') as String,
      name: (m['name'] ?? '') as String,
      email: (m['email'] ?? '') as String,
      phone: (m['phone'] ?? '') as String,
      updatedAt: _toDate(m['updatedAt']),
    );
  }

  /// If you ever read with a DocumentSnapshot directly:
  factory RecipientContact.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const <String, dynamic>{};
    return RecipientContact.fromMap(doc.id, m);
  }

  static DateTime _toDate(dynamic v) {
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return DateTime.now();
  }

  // ---------- Utils ----------

  @override
  String toString() =>
      'RecipientContact(id: $id, role: $role, name: $name, email: $email, phone: $phone, updatedAt: $updatedAt)';

  @override
  bool operator ==(Object other) {
    return other is RecipientContact &&
        other.id == id &&
        other.role == role &&
        other.name == name &&
        other.email == email &&
        other.phone == phone &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode =>
      id.hashCode ^
      role.hashCode ^
      name.hashCode ^
      email.hashCode ^
      phone.hashCode ^
      updatedAt.hashCode;
}
