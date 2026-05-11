// lib/features/meetings/presentation/pages/meeting_form_page.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart'; // for address → lat/lng

import '../../../../core/utils/ui_scale.dart';

class MeetingFormPage extends StatefulWidget {
  const MeetingFormPage({super.key});

  @override
  State<MeetingFormPage> createState() => _MeetingFormPageState();
}

class _MeetingFormPageState extends State<MeetingFormPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _lat = TextEditingController();
  final _lng = TextEditingController();
  final _radius = TextEditingController(text: '100');

  bool _isOnline = false;
  DateTime? _start;
  DateTime? _end;
  bool _saving = false;

  // Invites state
  List<String> _selectedInvitees = <String>[];
  bool _loadingCandidates = false;

  // uid -> label (email if available, else uid)
  final Map<String, String> _labelByUid = {};

  // Static Google Meet link (forced on every save)
  static const String kStaticMeetLink = 'https://meet.google.com/ana-hrxg-rbs';

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _lat.dispose();
    _lng.dispose();
    _radius.dispose();
    super.dispose();
  }

  // ───────────────────────────
  // Date pickers
  // ───────────────────────────
  Future<void> _pickStart() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _start ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
    );
    if (d == null) return;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_start ?? now),
    );
    if (t == null) return;

    setState(() => _start = DateTime(d.year, d.month, d.day, t.hour, t.minute));
    if (_end != null && _end!.isBefore(_start!)) {
      setState(() => _end = _start!.add(const Duration(hours: 1)));
    }
  }

  Future<void> _pickEnd() async {
    final base = _start ?? DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _end ?? base.add(const Duration(hours: 1)),
      firstDate: base,
      lastDate: base.add(const Duration(days: 730)),
    );
    if (d == null) return;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        _end ?? base.add(const Duration(hours: 1)),
      ),
    );
    if (t == null) return;

    setState(() => _end = DateTime(d.year, d.month, d.day, t.hour, t.minute));
  }

  // ───────────────────────────
  // Location helpers
  // ───────────────────────────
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

  Future<void> _useCurrentLocation() async {
    if (_isOnline) return;
    final ok = await _ensureLocationPermission();
    if (!ok) return;

    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      setState(() {
        _lat.text = pos.latitude.toStringAsFixed(6);
        _lng.text = pos.longitude.toStringAsFixed(6);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Location set: ${_lat.text}, ${_lng.text}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to get location: $e')));
      }
    }
  }

  /// Geocode the typed address to latitude/longitude and fill the fields.
  Future<void> _geocodeAddress() async {
    if (_isOnline) return;

    final query = _address.text.trim();
    if (query.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter an address first.')),
        );
      }
      return;
    }

    try {
      final results = await locationFromAddress(query);
      if (results.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No location found for that address.'),
            ),
          );
        }
        return;
      }

      final loc = results.first;
      setState(() {
        _lat.text = loc.latitude.toStringAsFixed(6);
        _lng.text = loc.longitude.toStringAsFixed(6);
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Location set from address: ${_lat.text}, ${_lng.text}',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to geocode address: $e')),
        );
      }
    }
  }

  // ───────────────────────────
  // Invite sheet
  // ───────────────────────────
  Future<void> _openInviteSheet() async {
    setState(() => _loadingCandidates = true);
    final currentUid = FirebaseAuth.instance.currentUser?.uid;

    final usersSnap = await FirebaseFirestore.instance
        .collection('users')
        .limit(500)
        .get();

    setState(() => _loadingCandidates = false);

    final List<String> candidates = [];
    for (final d in usersSnap.docs) {
      final data = d.data();
      final uid = (data['uid'] ?? d.id).toString();
      if (uid == currentUid) continue;

      final email = (data['email'] ?? '').toString().trim();
      if (email.isEmpty) continue; // only list users with email
      _labelByUid[uid] = email;
      candidates.add(uid);
    }

    final result = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        final selected = {..._selectedInvitees};
        return StatefulBuilder(
          builder: (ctx, setBS) => Padding(
            // ✅ UiScale applied here
            padding: EdgeInsets.only(
              left: UiScale.s(16),
              right: UiScale.s(16),
              top: UiScale.s(16),
              bottom: MediaQuery.of(ctx).viewInsets.bottom + UiScale.s(16),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: UiScale.s(40),
                    height: UiScale.s(5),
                    margin: EdgeInsets.only(bottom: UiScale.s(12)),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade400,
                      borderRadius: BorderRadius.circular(UiScale.s(3)),
                    ),
                  ),
                  Row(
                    children: [
                      Icon(Icons.person_add_alt_1, size: UiScale.s(20)),
                      SizedBox(width: UiScale.s(8)),
                      Text(
                        'Invite users (max 4)',
                        style: TextStyle(
                          fontSize: UiScale.s(16),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${selected.length}/4',
                        style: TextStyle(fontSize: UiScale.s(14)),
                      ),
                    ],
                  ),
                  SizedBox(height: UiScale.s(8)),
                  _InviteSearchableList(
                    items: candidates,
                    itemBuilderLabel: (uid) => _labelByUid[uid] ?? uid,
                    isChecked: (uid) => selected.contains(uid),
                    canToggle: (uid) =>
                        selected.contains(uid) || selected.length < 4,
                    onToggle: (uid) {
                      setBS(() {
                        if (selected.contains(uid)) {
                          selected.remove(uid);
                        } else if (selected.length < 4) {
                          selected.add(uid);
                        }
                      });
                    },
                  ),
                  SizedBox(height: UiScale.s(12)),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: Icon(Icons.close, size: UiScale.s(18)),
                          label: Text(
                            'Cancel',
                            style: TextStyle(fontSize: UiScale.s(14)),
                          ),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ),
                      SizedBox(width: UiScale.s(12)),
                      Expanded(
                        child: FilledButton.icon(
                          icon: Icon(Icons.save, size: UiScale.s(18)),
                          label: Text(
                            'Save',
                            style: TextStyle(fontSize: UiScale.s(14)),
                          ),
                          onPressed: () =>
                              Navigator.pop(ctx, selected.toList()),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (result != null) {
      setState(() => _selectedInvitees = result);
    }
  }

  // ───────────────────────────
  // Save meeting (FORCES static Meet link)
  // ───────────────────────────
  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_start == null || _end == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select start and end time.')),
      );
      return;
    }
    if (_end!.isBefore(_start!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End time must be after start time.')),
      );
      return;
    }

    final ownerUid = FirebaseAuth.instance.currentUser?.uid;
    if (ownerUid == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('You must be signed in.')));
      return;
    }

    double lat = 0, lng = 0, radius = 0;
    if (!_isOnline) {
      lat = double.tryParse(_lat.text.trim()) ?? 0;
      lng = double.tryParse(_lng.text.trim()) ?? 0;
      radius = double.tryParse(_radius.text.trim()) ?? 0;
      if (radius <= 0) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Radius must be > 0.')));
        return;
      }
    }

    setState(() => _saving = true);
    try {
      final db = FirebaseFirestore.instance;

      // ALWAYS use this link
      const meetLink = kStaticMeetLink;
      debugPrint('[MeetingFormPage] Using static meetLink: $meetLink');

      final data = {
        'name': _name.text.trim(),
        'ownerUid': ownerUid,
        'isOnline': _isOnline,
        'latitude': _isOnline ? null : lat,
        'longitude': _isOnline ? null : lng,
        'radiusMeters': _isOnline ? null : radius,
        'address': _isOnline ? null : _address.text.trim(),
        'startTime': Timestamp.fromDate(_start!),
        'endTime': Timestamp.fromDate(_end!),
        'invitedUserIds': _selectedInvitees,
        'meetLink': meetLink,
        'createdAt': FieldValue.serverTimestamp(),
      };

      final docRef = await db.collection('meetings').add(data);

      // Create per-user invite docs (include same link)
      if (_selectedInvitees.isNotEmpty) {
        final batch = db.batch();
        for (final userId in _selectedInvitees) {
          final invRef = docRef.collection('invites').doc(userId);
          batch.set(invRef, {
            'toUserId': userId,
            'fromUserId': ownerUid,
            'status': 'pending',
            'meetLink': meetLink,
            'createdAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
        await batch.commit();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Meeting created with static Meet link.'),
          ),
        );
        Navigator.pop(context, docRef.id);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to create meeting: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ───────────────────────────
  // UI
  // ───────────────────────────
  @override
  Widget build(BuildContext context) {
    final disabled = _isOnline;
    final subtle = Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey;

    return Scaffold(
      appBar: AppBar(title: const Text('Create Meeting')),
      body: Form(
        key: _form,
        child: ListView(
          // ✅ UiScale applied to padding
          padding: EdgeInsets.all(UiScale.s(16)),
          children: [
            TextFormField(
              controller: _name,
              decoration: InputDecoration(
                labelText: 'Meeting name',
                prefixIcon: Icon(Icons.event, size: UiScale.s(20)),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            SizedBox(height: UiScale.s(12)),

            SwitchListTile(
              value: _isOnline,
              onChanged: (v) => setState(() => _isOnline = v),
              title: Text(
                'Online meeting',
                style: TextStyle(fontSize: UiScale.s(14)),
              ),
              subtitle: Text(
                'Turn off for in-person (geofenced)',
                style: TextStyle(fontSize: UiScale.s(12.5)),
              ),
              contentPadding: EdgeInsets.zero,
            ),

            if (!disabled) ...[
              SizedBox(height: UiScale.s(6)),

              TextFormField(
                controller: _address,
                decoration: InputDecoration(
                  labelText: 'Meeting address (optional)',
                  prefixIcon: Icon(
                    Icons.location_on_outlined,
                    size: UiScale.s(20),
                  ),
                  helperText:
                      'Type an address to auto-fill latitude/longitude.',
                  helperStyle: TextStyle(fontSize: UiScale.s(12)),
                ),
              ),

              SizedBox(height: UiScale.s(6)),

              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  spacing: UiScale.s(8),
                  children: [
                    TextButton.icon(
                      onPressed: _geocodeAddress,
                      icon: Icon(Icons.search, size: UiScale.s(18)),
                      label: Text(
                        'Find address',
                        style: TextStyle(fontSize: UiScale.s(13.5)),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _useCurrentLocation,
                      icon: Icon(Icons.my_location, size: UiScale.s(18)),
                      label: Text(
                        'Use my current location',
                        style: TextStyle(fontSize: UiScale.s(13.5)),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _lat,
                    enabled: !disabled,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Latitude',
                      prefixIcon: Icon(Icons.place, size: UiScale.s(20)),
                    ),
                    validator: (v) {
                      if (_isOnline) return null;
                      final d = double.tryParse(v?.trim() ?? '');
                      return d == null ? 'Enter a number' : null;
                    },
                  ),
                ),
                SizedBox(width: UiScale.s(12)),
                Expanded(
                  child: TextFormField(
                    controller: _lng,
                    enabled: !disabled,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Longitude',
                      prefixIcon: Icon(
                        Icons.place_outlined,
                        size: UiScale.s(20),
                      ),
                    ),
                    validator: (v) {
                      if (_isOnline) return null;
                      final d = double.tryParse(v?.trim() ?? '');
                      return d == null ? 'Enter a number' : null;
                    },
                  ),
                ),
              ],
            ),

            SizedBox(height: UiScale.s(12)),
            TextFormField(
              controller: _radius,
              enabled: !disabled,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Radius (meters)',
                prefixIcon: Icon(Icons.radar, size: UiScale.s(20)),
              ),
              validator: (v) {
                if (_isOnline) return null;
                final d = double.tryParse(v?.trim() ?? '');
                return (d == null || d <= 0) ? 'Enter meters > 0' : null;
              },
            ),

            SizedBox(height: UiScale.s(12)),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.schedule, size: UiScale.s(20)),
              title: Text(
                _start == null ? 'Pick start' : _start!.toLocal().toString(),
                style: TextStyle(fontSize: UiScale.s(14)),
              ),
              onTap: _pickStart,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.schedule_send, size: UiScale.s(20)),
              title: Text(
                _end == null ? 'Pick end' : _end!.toLocal().toString(),
                style: TextStyle(fontSize: UiScale.s(14)),
              ),
              onTap: _pickEnd,
            ),

            SizedBox(height: UiScale.s(12)),
            Row(
              children: [
                Icon(Icons.group_add, size: UiScale.s(20)),
                SizedBox(width: UiScale.s(12)),
                Expanded(
                  child: Text(
                    'Invite users',
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(fontSize: UiScale.s(16)),
                  ),
                ),
                if (_loadingCandidates)
                  Padding(
                    padding: EdgeInsets.only(right: UiScale.s(8)),
                    child: SizedBox(
                      width: UiScale.s(18),
                      height: UiScale.s(18),
                      child: const CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                Text(
                  '${_selectedInvitees.length}/4',
                  style: TextStyle(color: subtle, fontSize: UiScale.s(13)),
                ),
                SizedBox(width: UiScale.s(8)),
                OutlinedButton(
                  onPressed: _openInviteSheet,
                  child: Text(
                    'Select',
                    style: TextStyle(fontSize: UiScale.s(13.5)),
                  ),
                ),
              ],
            ),
            SizedBox(height: UiScale.s(8)),

            if (_selectedInvitees.isNotEmpty)
              Wrap(
                spacing: UiScale.s(6),
                runSpacing: -UiScale.s(6),
                children: _selectedInvitees
                    .map(
                      (u) => Chip(
                        avatar: Icon(Icons.person, size: UiScale.s(18)),
                        label: Text(
                          _labelByUid[u] ?? u,
                          style: TextStyle(fontSize: UiScale.s(13.5)),
                        ),
                        onDeleted: () {
                          setState(() {
                            _selectedInvitees.remove(u);
                          });
                        },
                      ),
                    )
                    .toList(),
              ),

            SizedBox(height: UiScale.s(20)),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: Icon(Icons.save, size: UiScale.s(18)),
                label: Text(
                  _saving ? 'Saving…' : 'Create meeting',
                  style: TextStyle(fontSize: UiScale.s(14)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Searchable checklist used by the invite sheet.
class _InviteSearchableList extends StatefulWidget {
  const _InviteSearchableList({
    required this.items,
    required this.itemBuilderLabel,
    required this.isChecked,
    required this.canToggle,
    required this.onToggle,
  });

  final List<String> items; // list of userIds
  final String Function(String id) itemBuilderLabel; // returns email label
  final bool Function(String id) isChecked;
  final bool Function(String id) canToggle;
  final void Function(String id) onToggle;

  @override
  State<_InviteSearchableList> createState() => _InviteSearchableListState();
}

class _InviteSearchableListState extends State<_InviteSearchableList> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final filtered = _query.isEmpty
        ? widget.items
        : widget.items
              .where(
                (id) => widget
                    .itemBuilderLabel(id)
                    .toLowerCase()
                    .contains(_query.toLowerCase()),
              )
              .toList();

    return Expanded(
      child: Column(
        children: [
          TextField(
            decoration: InputDecoration(
              prefixIcon: Icon(Icons.search, size: UiScale.s(18)),
              hintText: 'Search users',
              hintStyle: TextStyle(fontSize: UiScale.s(13.5)),
            ),
            style: TextStyle(fontSize: UiScale.s(14)),
            onChanged: (v) => setState(() => _query = v),
          ),
          SizedBox(height: UiScale.s(8)),
          Expanded(
            child: ListView.separated(
              itemCount: filtered.length,
              separatorBuilder: (_, __) => Divider(height: UiScale.s(1)),
              itemBuilder: (_, i) {
                final uid = filtered[i];
                final checked = widget.isChecked(uid);
                final enabled = widget.canToggle(uid);
                final emailLabel = widget.itemBuilderLabel(uid);

                return ListTile(
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: UiScale.s(8),
                    vertical: UiScale.s(2),
                  ),
                  leading: CircleAvatar(
                    radius: UiScale.s(20),
                    child: Icon(Icons.person, size: UiScale.s(18)),
                  ),
                  title: Text(
                    emailLabel,
                    style: TextStyle(fontSize: UiScale.s(14)),
                  ),
                  trailing: Checkbox(
                    value: checked,
                    onChanged: enabled ? (v) => widget.onToggle(uid) : null,
                  ),
                  onTap: enabled ? () => widget.onToggle(uid) : null,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// OPTIONAL: one-time migration to set the static link on existing docs
// ─────────────────────────────────────────────────────────────────────────────
Future<void> migrateAllMeetingLinksToStatic() async {
  const newLink = 'https://meet.google.com/ana-hrxg-rbs';
  final db = FirebaseFirestore.instance;
  final snap = await db.collection('meetings').get();

  final batch = db.batch();
  for (final d in snap.docs) {
    final data = d.data();
    final current = (data['meetLink'] ?? '').toString().trim();
    if (current != newLink) {
      batch.update(d.reference, {'meetLink': newLink});
    }
  }
  await batch.commit();
  debugPrint(
    '[MeetingFormPage] Migration complete → all meetLink set to static.',
  );
}
