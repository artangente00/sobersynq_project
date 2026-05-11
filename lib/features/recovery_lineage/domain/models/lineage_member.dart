enum LineageRole { self, ancestor, sponsee, sibling, tag }

class LineageMember {
  const LineageMember({
    required this.id,
    required this.displayName,
    this.photoUrl,
    this.email,
    this.sobrietyStartDate,
    this.generation = 0,
    this.role = LineageRole.self,
    this.sponsorId,
    List<String>? sponseeIds,
    List<String>? tagIds,
  })  : sponseeIds = sponseeIds ?? const [],
        tagIds = tagIds ?? const [];

  final String id;
  final String displayName;
  final String? photoUrl;
  final String? email;
  final DateTime? sobrietyStartDate;
  final int generation;
  final LineageRole role;
  final String? sponsorId;
  final List<String> sponseeIds;
  final List<String> tagIds;

  factory LineageMember.fromMap(
    Map<String, dynamic> data, {
    required String id,
    required LineageRole role,
    int generation = 0,
  }) {
    DateTime? sobrietyDate;
    final rawSobriety = data['sobrietyStartDate'];
    if (rawSobriety is DateTime) {
      sobrietyDate = rawSobriety;
    } else if (rawSobriety != null) {
      try {
        sobrietyDate = DateTime.tryParse(rawSobriety.toString());
      } catch (_) {
        sobrietyDate = null;
      }
    }

    final rawName = (data['fullName'] ??
            data['displayName'] ??
            data['username'] ??
            '')
        .toString()
        .trim();
    final computedName = rawName.isNotEmpty
        ? rawName
        : (data['email']?.toString().split('@').first ?? 'Community Member');

    return LineageMember(
      id: id,
      displayName: computedName,
      photoUrl: (data['profilePhotoUrl'] ?? data['photoUrl'])?.toString(),
      email: data['email']?.toString(),
      sobrietyStartDate: sobrietyDate,
      generation: generation,
      role: role,
      sponsorId: () {
        final rawSponsor = data['sponsorId'];
        if (rawSponsor == null) return null;
        final sponsorValue = rawSponsor.toString().trim();
        return sponsorValue.isEmpty ? null : sponsorValue;
      }(),
      sponseeIds: (data['sponseeIds'] as List<dynamic>? ?? [])
          .map((item) => item.toString())
          .where((id) => id.isNotEmpty)
          .toList(),
      tagIds: (data['lineageTagIds'] as List<dynamic>? ?? [])
          .map((item) => item.toString())
          .where((id) => id.isNotEmpty)
          .toList(),
    );
  }

  LineageMember copyWith({
    String? id,
    String? displayName,
    String? photoUrl,
    String? email,
    DateTime? sobrietyStartDate,
    int? generation,
    LineageRole? role,
    String? sponsorId,
    List<String>? sponseeIds,
    List<String>? tagIds,
  }) {
    return LineageMember(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      email: email ?? this.email,
      sobrietyStartDate: sobrietyStartDate ?? this.sobrietyStartDate,
      generation: generation ?? this.generation,
      role: role ?? this.role,
      sponsorId: sponsorId ?? this.sponsorId,
      sponseeIds: sponseeIds ?? this.sponseeIds,
      tagIds: tagIds ?? this.tagIds,
    );
  }

  String get initials {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty) return '?';
    final parts = trimmed.split(RegExp(r'\s+'));

    if (parts.length == 1) {
      final word = parts.first;
      if (word.length >= 2) {
        return word.substring(0, 2).toUpperCase();
      }
      return word.toUpperCase();
    }

    final first = parts.first.isNotEmpty ? parts.first[0] : '';
    final last = parts.last.isNotEmpty ? parts.last[0] : '';
    final combined = (first + last).trim();
    return combined.isNotEmpty ? combined.toUpperCase() : '?';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! LineageMember) return false;
    return other.id == id &&
        other.displayName == displayName &&
        other.photoUrl == photoUrl &&
        other.email == email &&
        other.sobrietyStartDate == sobrietyStartDate &&
        other.generation == generation &&
        other.role == role &&
        other.sponsorId == sponsorId &&
        _listEquals(other.sponseeIds, sponseeIds) &&
        _listEquals(other.tagIds, tagIds);
  }

  @override
  int get hashCode => Object.hash(
        id,
        displayName,
        photoUrl,
        email,
        sobrietyStartDate,
        generation,
        role,
        sponsorId,
        Object.hashAll(sponseeIds),
        Object.hashAll(tagIds),
      );

  bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
