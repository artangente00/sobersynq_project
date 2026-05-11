// lib/features/meetings/presentation/pages/meetings_list_page.dart
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';

import '../../../../core/models/meetings.dart';
import 'meeting_attendance_page.dart';
import 'meeting_form_page.dart';
import 'weekly_reports_page.dart';

enum _MeetFilter { all, owned, invited, accepted }

class MeetingsListPage extends StatefulWidget {
  const MeetingsListPage({super.key});

  @override
  State<MeetingsListPage> createState() => _MeetingsListPageState();
}

class _MeetingsListPageState extends State<MeetingsListPage> {
  _MeetFilter _filter = _MeetFilter.all;

  // “Meetings near me” state
  bool _nearMeOnly = false;
  double? _currentLat;
  double? _currentLng;

  // Search
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final uid = user?.uid;
    if (uid == null) {
      return const Scaffold(
        body: Center(child: Text('Please sign in to view meetings.')),
      );
    }

    final emailLower = (user!.email ?? '').toLowerCase();
    final scheme = Theme.of(context).colorScheme;

    final ownedStream = FirebaseFirestore.instance
        .collection('meetings')
        .where('ownerUid', isEqualTo: uid)
        .limit(200)
        .snapshots();

    final invitedStream = FirebaseFirestore.instance
        .collection('meetings')
        .where('invitedUserIds', arrayContains: uid)
        .limit(200)
        .snapshots();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Electric Court Cards'),
        actions: [
          IconButton(
            tooltip: 'Weekly Reports',
            icon: const Icon(Icons.description_outlined),
            onPressed: () => Get.to(() => const WeeklyReportsPage()),
          ),
          IconButton(
            tooltip: 'Create meeting',
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () async {
              final created = await Get.to(() => const MeetingFormPage());
              if (created != null && mounted) {
                Get.snackbar('Meeting', 'Meeting created successfully!');
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 12),

          // ────────────────────────────────
          // Find Meetings Near Me (pill button)
          // ────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  backgroundColor: _nearMeOnly
                      ? scheme.primary
                      : scheme.primary.withOpacity(0.16),
                  foregroundColor: _nearMeOnly ? Colors.white : scheme.primary,
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                  side: BorderSide(
                    color: _nearMeOnly
                        ? scheme.primary
                        : scheme.primary.withOpacity(0.35),
                  ),
                ),
                icon: Icon(
                  _nearMeOnly ? Icons.my_location : Icons.location_searching,
                  size: 20,
                ),
                label: Text(
                  _nearMeOnly
                      ? 'Showing Meetings Near You'
                      : 'Find Meetings Near Me',
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onPressed: _toggleNearMe,
              ),
            ),
          ),

          const SizedBox(height: 8),

          // ────────────────────────────────
          // Search bar
          // ────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search meetings by name',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                filled: true,
                fillColor: Colors.white.withOpacity(0.04),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide(color: Colors.white.withOpacity(0.10)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide(color: Colors.white.withOpacity(0.10)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide(color: scheme.primary, width: 1.4),
                ),
              ),
              style: const TextStyle(fontSize: 14),
              onChanged: (value) {
                setState(() => _searchQuery = value);
              },
            ),
          ),

          const SizedBox(height: 10),

          // ────────────────────────────────
          // FILTERS: All / Owned / Invited / Accepted
          // ────────────────────────────────
          _FilterRow(
            value: _filter,
            onChanged: (f) => setState(() => _filter = f),
          ),

          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: ownedStream,
              builder: (context, ownedSnap) {
                if (ownedSnap.connectionState == ConnectionState.waiting) {
                  return const _SkeletonList();
                }
                if (ownedSnap.hasError) {
                  return Center(
                    child: Text(
                      'Error loading meetings: ${ownedSnap.error}',
                      style: const TextStyle(color: Colors.red),
                    ),
                  );
                }

                return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: invitedStream,
                  builder: (context, invitedSnap) {
                    final ownedDocs = ownedSnap.data?.docs ?? const [];
                    if (invitedSnap.connectionState ==
                            ConnectionState.waiting &&
                        ownedDocs.isEmpty) {
                      return const _SkeletonList();
                    }
                    if (invitedSnap.hasError) {
                      return Center(
                        child: Text(
                          'Error loading invited meetings: ${invitedSnap.error}',
                          style: const TextStyle(color: Colors.red),
                        ),
                      );
                    }

                    final invitedDocs = invitedSnap.data?.docs ?? const [];
                    final ownedIds = {for (final d in ownedDocs) d.id};

                    // Merge & dedupe (owned wins)
                    final Map<
                      String,
                      QueryDocumentSnapshot<Map<String, dynamic>>
                    >
                    byId = {};
                    for (final d in invitedDocs) byId[d.id] = d;
                    for (final d in ownedDocs) byId[d.id] = d;

                    var merged = byId.values.toList();

                    // Base filter by ownership / invited / accepted
                    if (_filter == _MeetFilter.owned) {
                      merged = merged
                          .where((d) => ownedIds.contains(d.id))
                          .toList();
                    } else if (_filter == _MeetFilter.invited) {
                      // Only show meetings where:
                      //  - you are NOT the owner
                      //  - you are NOT already accepted
                      merged = merged.where((d) {
                        final data = d.data();
                        final isOwned = ownedIds.contains(d.id);
                        final isAccepted = _isMeetingAcceptedForUser(
                          data,
                          uid,
                          emailLower,
                        );
                        return !isOwned && !isAccepted;
                      }).toList();
                    } else if (_filter == _MeetFilter.accepted) {
                      merged = merged.where((d) {
                        final data = d.data();
                        // Accepted means: user has status=accepted on this meeting
                        return _isMeetingAcceptedForUser(data, uid, emailLower);
                      }).toList();
                    }

                    if (merged.isEmpty) {
                      return _EmptyState(
                        hideCreateButton:
                            _filter == _MeetFilter.invited ||
                            _filter == _MeetFilter.accepted,
                      );
                    }

                    // Build Meeting models, sort, and render rows.
                    final items =
                        merged.map(_docToMeeting).whereType<Meeting>().toList()
                          ..sort((a, b) => b.startTime.compareTo(a.startTime));

                    // Apply “near me” filter if enabled and we have a location
                    final usingNearMe =
                        _nearMeOnly &&
                        _currentLat != null &&
                        _currentLng != null;

                    if (usingNearMe) {
                      items.retainWhere((m) {
                        if (m.isOnline) return false; // only physical meetings
                        final lat = m.latitude;
                        final lng = m.longitude;
                        if (lat == 0 && lng == 0) return false;

                        final distance = _distanceMeters(
                          _currentLat!,
                          _currentLng!,
                          lat,
                          lng,
                        );

                        // Use meeting’s radius if set, else a default (50km)
                        final allowedRadius = (m.radiusMeters > 0
                            ? m.radiusMeters
                            : 50000.0);

                        return distance <= allowedRadius;
                      });
                    }

                    // Apply search filter
                    if (_searchQuery.trim().isNotEmpty) {
                      final q = _searchQuery.toLowerCase();
                      items.retainWhere(
                        (m) => m.name.toLowerCase().contains(q),
                      );
                    }

                    // If, after filters, nothing matches, show empty
                    if (items.isEmpty) {
                      return _EmptyState(
                        hideCreateButton:
                            _filter == _MeetFilter.invited ||
                            _filter == _MeetFilter.accepted,
                      );
                    }

                    // Keep raw data for fallback status derivation.
                    final Map<String, Map<String, dynamic>> rawById = {
                      for (final d in merged) d.id: d.data(),
                    };

                    return ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 4),
                      itemBuilder: (context, i) {
                        final m = items[i];
                        final isOwner = ownedIds.contains(m.id);
                        return _MeetingRow(
                          meeting: m,
                          isOwner: isOwner,
                          rawMeeting: rawById[m.id],
                          onDelete: _confirmAndDelete,
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ───────────── “Meetings near me” helpers ─────────────

  Future<bool> _ensureLocationPermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location services are disabled.')),
        );
      }
      return false;
    }

    LocationPermission perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location permission denied.')),
        );
      }
      return false;
    }
    if (perm == LocationPermission.deniedForever) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Location permission is permanently denied. Enable it in Settings.',
            ),
          ),
        );
      }
      return false;
    }
    return true;
  }

  Future<void> _toggleNearMe() async {
    // Turn off filter
    if (_nearMeOnly) {
      setState(() => _nearMeOnly = false);
      return;
    }

    final ok = await _ensureLocationPermission();
    if (!ok) return;

    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      setState(() {
        _currentLat = pos.latitude;
        _currentLng = pos.longitude;
        _nearMeOnly = true;
      });
      if (mounted) {
        Get.snackbar('Location', 'Showing meetings near your location');
      }
    } catch (e) {
      if (mounted) {
        Get.snackbar(
          'Location error',
          e.toString(),
          backgroundColor: Colors.red.shade700,
          colorText: Colors.white,
        );
      }
    }
  }

  double _distanceMeters(double lat1, double lon1, double lat2, double lon2) {
    const earthRadius = 6371000.0; // meters
    final phi1 = lat1 * math.pi / 180.0;
    final phi2 = lat2 * math.pi / 180.0;
    final dPhi = (lat2 - lat1) * math.pi / 180.0;
    final dLambda = (lon2 - lon1) * math.pi / 180.0;

    final a =
        math.sin(dPhi / 2) * math.sin(dPhi / 2) +
        math.cos(phi1) *
            math.cos(phi2) *
            math.sin(dLambda / 2) *
            math.sin(dLambda / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadius * c;
  }

  // ───────────── Accepted helper (meeting-level) ─────────────
  static bool _isMeetingAcceptedForUser(
    Map<String, dynamic>? data,
    String uid,
    String emailLower,
  ) {
    if (data == null) return false;

    // inviteStatusByUser[uid] == 'accepted'
    final mapByUid = data['inviteStatusByUser'];
    if (mapByUid is Map && mapByUid[uid] != null) {
      final s = mapByUid[uid].toString().toLowerCase();
      if (s == 'accepted') return true;
    }

    // inviteStatusByEmail[emailLower] == 'accepted'
    final mapByEmail = data['inviteStatusByEmail'];
    if (mapByEmail is Map && emailLower.isNotEmpty) {
      final v = mapByEmail[emailLower] ?? mapByEmail[emailLower.toUpperCase()];
      if (v != null && v.toString().toLowerCase() == 'accepted') {
        return true;
      }
    }

    // acceptedUserIds / acceptedEmails
    final List accUids = (data['acceptedUserIds'] as List?) ?? const [];
    final List accEmailsRaw = (data['acceptedEmails'] as List?) ?? const [];
    final List accEmails = accEmailsRaw
        .map((e) => e.toString().toLowerCase())
        .toList();

    if (accUids.contains(uid) || accEmails.contains(emailLower)) {
      return true;
    }

    return false;
  }

  // ───────────── Delete flow (owner-only) ─────────────
  Future<void> _confirmAndDelete(BuildContext context, String meetingId) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete meeting?'),
        content: const Text(
          'This will remove the meeting and its attendance records. '
          'You cannot undo this action.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (sure != true) return;

    try {
      await _deleteMeetingCascade(meetingId);
      if (mounted) {
        Get.snackbar('Meeting', 'Meeting deleted');
      }
    } catch (e) {
      if (mounted) {
        Get.snackbar(
          'Delete failed',
          e.toString(),
          backgroundColor: Colors.red.shade700,
          colorText: Colors.white,
        );
      }
    }
  }

  Future<void> _deleteMeetingCascade(String meetingId) async {
    final firestore = FirebaseFirestore.instance;
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final ref = firestore.collection('meetings').doc(meetingId);

    final snap = await ref.get();
    if (!snap.exists) throw Exception('Meeting not found.');
    final data = snap.data() as Map<String, dynamic>;
    if ((data['ownerUid'] ?? '') != uid) {
      throw Exception('You can only delete meetings you own.');
    }

    final attendance = await ref.collection('attendance').get();
    final batch = firestore.batch();
    for (final d in attendance.docs) {
      batch.delete(d.reference);
    }
    batch.delete(ref);
    await batch.commit();
  }

  // Build Meeting from doc; swallow malformed rows.
  static Meeting? _docToMeeting(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final data = d.data();
    try {
      return Meeting(
        id: d.id,
        name: (data['name'] ?? '') as String,
        isOnline: (data['isOnline'] ?? false) as bool,
        latitude: (data['isOnline'] == true)
            ? 0
            : ((data['latitude'] as num?)?.toDouble() ?? 0),
        longitude: (data['isOnline'] == true)
            ? 0
            : ((data['longitude'] as num?)?.toDouble() ?? 0),
        radiusMeters: (data['isOnline'] == true)
            ? 0
            : ((data['radiusMeters'] as num?)?.toDouble() ?? 0),
        startTime: (data['startTime'] as Timestamp).toDate(),
        endTime: (data['endTime'] as Timestamp).toDate(),
      );
    } catch (_) {
      return null;
    }
  }
}

/// ─────────────────────────────────────────────────────────
/// One row that resolves the viewer’s status by:
/// 1) Streaming invites/{uid}
/// 2) If not found, streaming invites/{emailLower}
/// 3) If still not found, fallback to meeting-level maps/arrays.
class _MeetingRow extends StatelessWidget {
  const _MeetingRow({
    required this.meeting,
    required this.isOwner,
    required this.rawMeeting,
    required this.onDelete,
  });

  final Meeting meeting;
  final bool isOwner;
  final Map<String, dynamic>? rawMeeting;
  final Future<void> Function(BuildContext, String) onDelete;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;
    final uid = user.uid;
    final emailLower = (user.email ?? '').toLowerCase();
    final df = DateFormat('EEE, MMM d • h:mm a');

    final uidInviteRef = FirebaseFirestore.instance
        .collection('meetings')
        .doc(meeting.id)
        .collection('invites')
        .doc(uid);

    final emailInviteRef = FirebaseFirestore.instance
        .collection('meetings')
        .doc(meeting.id)
        .collection('invites')
        .doc(emailLower);

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: uidInviteRef.snapshots(),
      builder: (context, uidSnap) {
        String? status;
        if (uidSnap.hasData && uidSnap.data!.exists) {
          status = (uidSnap.data!.data()?['status'] ?? 'pending')
              .toString()
              .toLowerCase();
        }

        if (status == null && emailLower.isNotEmpty) {
          // Try email doc
          return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: emailInviteRef.snapshots(),
            builder: (context, emailSnap) {
              String? s = status;
              if (emailSnap.hasData && emailSnap.data!.exists) {
                s = (emailSnap.data!.data()?['status'] ?? 'pending')
                    .toString()
                    .toLowerCase();
              }
              s ??= _fallbackFromMeeting(rawMeeting, uid, emailLower);

              return _tile(context, df, s);
            },
          );
        }

        status ??= _fallbackFromMeeting(rawMeeting, uid, emailLower);
        return _tile(context, df, status);
      },
    );
  }

  String _fallbackFromMeeting(
    Map<String, dynamic>? mdata,
    String uid,
    String emailLower,
  ) {
    if (mdata == null) return 'pending';

    final mapByUid = mdata['inviteStatusByUser'];
    if (mapByUid is Map && mapByUid[uid] != null) {
      return mapByUid[uid].toString().toLowerCase();
    }
    final mapByEmail = mdata['inviteStatusByEmail'];
    if (mapByEmail is Map && emailLower.isNotEmpty) {
      final v = mapByEmail[emailLower] ?? mapByEmail[emailLower.toUpperCase()];
      if (v != null) return v.toString().toLowerCase();
    }

    final List accUids = (mdata['acceptedUserIds'] as List?) ?? const [];
    final List decUids = (mdata['declinedUserIds'] as List?) ?? const [];
    final List accEmails =
        (mdata['acceptedEmails'] as List?)
            ?.map((e) => e.toString().toLowerCase())
            .toList() ??
        const [];
    final List decEmails =
        (mdata['declinedEmails'] as List?)
            ?.map((e) => e.toString().toLowerCase())
            .toList() ??
        const [];

    if (accUids.contains(uid) || accEmails.contains(emailLower)) {
      return 'accepted';
    }
    if (decUids.contains(uid) || decEmails.contains(emailLower)) {
      return 'declined';
    }

    return 'pending';
  }

  Widget _tile(BuildContext context, DateFormat df, String status) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Card(
        elevation: 2,
        color: scheme.surface.withOpacity(0.95),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Get.to(() => MeetingAttendancePage(meeting: meeting)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                // Leading icon in a circular container
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: scheme.primary.withOpacity(0.12),
                  ),
                  child: Icon(
                    meeting.isOnline ? Icons.wifi : Icons.place,
                    color: scheme.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),

                // Main text
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          // Name
                          Expanded(
                            child: Text(
                              meeting.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (!isOwner) _StatusPill(status: status),
                          if (isOwner)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: scheme.primary.withOpacity(0.4),
                                ),
                                color: scheme.primary.withOpacity(0.08),
                              ),
                              child: Text(
                                'OWNER',
                                style: TextStyle(
                                  fontSize: 10,
                                  letterSpacing: 0.7,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.primary,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),

                      // Date/time
                      Text(
                        '${df.format(meeting.startTime)} — ${df.format(meeting.endTime)}',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: scheme.onSurface.withOpacity(0.80),
                        ),
                      ),

                      const SizedBox(height: 2),

                      // Location / radius
                      Text(
                        meeting.isOnline
                            ? 'Online meeting'
                            : '${meeting.radiusMeters.toStringAsFixed(0)} m radius',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: scheme.onSurface.withOpacity(0.65),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                // Trailing icons
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isOwner)
                      InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () async => await onDelete(context, meeting.id),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: Colors.red.withOpacity(0.08),
                          ),
                          child: const Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: Colors.redAccent,
                          ),
                        ),
                      ),
                    const SizedBox(height: 6),
                    Icon(
                      Icons.chevron_right,
                      size: 20,
                      color: scheme.onSurface.withOpacity(0.7),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ───────────── UI helpers ─────────────

class _FilterRow extends StatelessWidget {
  const _FilterRow({required this.value, required this.onChanged});
  final _MeetFilter value;
  final ValueChanged<_MeetFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: scheme.surface.withOpacity(0.6),
          border: Border.all(color: scheme.outline.withOpacity(0.4)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _FilterChip(
              label: 'All',
              selected: value == _MeetFilter.all,
              onTap: () => onChanged(_MeetFilter.all),
            ),
            _FilterChip(
              label: 'Owned',
              selected: value == _MeetFilter.owned,
              onTap: () => onChanged(_MeetFilter.owned),
            ),
            _FilterChip(
              label: 'Invited',
              selected: value == _MeetFilter.invited,
              onTap: () => onChanged(_MeetFilter.invited),
            ),
            _FilterChip(
              label: 'Accepted',
              selected: value == _MeetFilter.accepted,
              onTap: () => onChanged(_MeetFilter.accepted),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sel = selected;
    final scheme = Theme.of(context).colorScheme;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: sel ? scheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (sel) ...[
                const Icon(Icons.check, size: 15, color: Colors.white),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  color: sel ? Colors.white : scheme.onSurface,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});
  final String status; // pending | accepted | declined

  @override
  Widget build(BuildContext context) {
    final s = status.toLowerCase();
    Color bg, border, fg;
    String text;

    switch (s) {
      case 'accepted':
        bg = Colors.green.withOpacity(.16);
        border = Colors.green.withOpacity(.35);
        fg = Colors.green.shade700;
        text = 'ACCEPTED';
        break;
      case 'declined':
        bg = Colors.red.withOpacity(.16);
        border = Colors.red.withOpacity(.35);
        fg = Colors.red.shade700;
        text = 'DECLINED';
        break;
      default:
        final primary = Theme.of(context).colorScheme.primary;
        bg = primary.withOpacity(.15);
        border = primary.withOpacity(.35);
        fg = primary;
        text = 'INVITED';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: bg,
        border: Border.all(color: border),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
          letterSpacing: .6,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({this.hideCreateButton = false});
  final bool hideCreateButton;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.event_busy, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            const Text('No meetings yet.'),
            const SizedBox(height: 8),
            if (!hideCreateButton)
              FilledButton.icon(
                icon: const Icon(Icons.add_location_alt),
                label: const Text('Create a meeting'),
                onPressed: () async {
                  final created = await Get.to(() => const MeetingFormPage());
                  if (created != null) {
                    Get.snackbar('Meeting', 'Meeting created successfully!');
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _SkeletonList extends StatelessWidget {
  const _SkeletonList();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: 8,
      itemBuilder: (_, __) => const ListTile(
        leading: CircleAvatar(backgroundColor: Color(0x11000000)),
        title: _ShimmerBar(width: 160),
        subtitle: _ShimmerBar(width: 220),
      ),
    );
  }
}

class _ShimmerBar extends StatelessWidget {
  const _ShimmerBar({required this.width});
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: 12,
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0x11000000),
        borderRadius: BorderRadius.circular(6),
      ),
    );
  }
}
