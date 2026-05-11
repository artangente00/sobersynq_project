// lib/features/meetings/presentation/pages/meeting_form_page.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart'; // 👈 for address → lat/lng

class MeetingFormPage extends StatefulWidget {
  const MeetingFormPage({super.key});

  @override
  State<MeetingFormPage> createState() => _MeetingFormPageState();
}

class _MeetingFormPageState extends State<MeetingFormPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _address = TextEditingController(); // 👈 NEW: address field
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
    _address.dispose(); // 👈 dispose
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
    if (_isOnline) return; // online meetings don’t need physical address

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
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade400,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.person_add_alt_1),
                      const SizedBox(width: 8),
                      const Text(
                        'Invite users (max 4)',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Text('${selected.length}/4'),
                    ],
                  ),
                  const SizedBox(height: 8),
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
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.close),
                          label: const Text('Cancel'),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          icon: const Icon(Icons.save),
                          label: const Text('Save'),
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

      // ⛓️ ALWAYS use this link
      const meetLink = kStaticMeetLink;
      debugPrint('[MeetingFormPage] Using static meetLink: $meetLink');

      final data = {
        'name': _name.text.trim(),
        'ownerUid': ownerUid,
        'isOnline': _isOnline,
        'latitude': _isOnline ? null : lat,
        'longitude': _isOnline ? null : lng,
        'radiusMeters': _isOnline ? null : radius,
        'address': _isOnline ? null : _address.text.trim(), // 👈 store address
        'startTime': Timestamp.fromDate(_start!),
        'endTime': Timestamp.fromDate(_end!),
        'invitedUserIds': _selectedInvitees,
        'meetLink': meetLink, // 👈 FORCE here
        'createdAt': FieldValue.serverTimestamp(),
      };

      final docRef = await db.collection('meetings').add(data);

      // Optional: read back to confirm
      final saved = await docRef.get();
      debugPrint(
        '[MeetingFormPage] Saved meetLink: ${saved.data()?['meetLink']}',
      );

      // Create per-user invite docs (include same link)
      if (_selectedInvitees.isNotEmpty) {
        final batch = db.batch();
        for (final userId in _selectedInvitees) {
          final invRef = docRef.collection('invites').doc(userId);
          batch.set(invRef, {
            'toUserId': userId,
            'fromUserId': ownerUid,
            'status': 'pending',
            'meetLink': meetLink, // 👈 same link on invites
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
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(
                labelText: 'Meeting name',
                prefixIcon: Icon(Icons.event),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),

            SwitchListTile(
              value: _isOnline,
              onChanged: (v) => setState(() => _isOnline = v),
              title: const Text('Online meeting'),
              subtitle: const Text('Turn off for in-person (geofenced)'),
            ),

            if (!disabled) ...[
              const SizedBox(height: 6),

              // 👇 New address field for geocoding
              TextFormField(
                controller: _address,
                decoration: const InputDecoration(
                  labelText: 'Meeting address (optional)',
                  prefixIcon: Icon(Icons.location_on_outlined),
                  helperText:
                      'Type an address to auto-fill latitude/longitude.',
                ),
              ),

              const SizedBox(height: 6),

              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  spacing: 8,
                  children: [
                    TextButton.icon(
                      onPressed: _geocodeAddress,
                      icon: const Icon(Icons.search),
                      label: const Text('Find address'),
                    ),
                    TextButton.icon(
                      onPressed: _useCurrentLocation,
                      icon: const Icon(Icons.my_location),
                      label: const Text('Use my current location'),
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
                    decoration: const InputDecoration(
                      labelText: 'Latitude',
                      prefixIcon: Icon(Icons.place),
                    ),
                    validator: (v) {
                      if (_isOnline) return null;
                      final d = double.tryParse(v?.trim() ?? '');
                      return d == null ? 'Enter a number' : null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _lng,
                    enabled: !disabled,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Longitude',
                      prefixIcon: Icon(Icons.place_outlined),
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

            const SizedBox(height: 12),
            TextFormField(
              controller: _radius,
              enabled: !disabled,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Radius (meters)',
                prefixIcon: Icon(Icons.radar),
              ),
              validator: (v) {
                if (_isOnline) return null;
                final d = double.tryParse(v?.trim() ?? '');
                return (d == null || d <= 0) ? 'Enter meters > 0' : null;
              },
            ),

            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.schedule),
              title: Text(
                _start == null ? 'Pick start' : _start!.toLocal().toString(),
              ),
              onTap: _pickStart,
            ),
            ListTile(
              leading: const Icon(Icons.schedule_send),
              title: Text(
                _end == null ? 'Pick end' : _end!.toLocal().toString(),
              ),
              onTap: _pickEnd,
            ),

            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.group_add),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Invite users',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (_loadingCandidates)
                  const Padding(
                    padding: EdgeInsets.only(right: 8),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                Text(
                  '${_selectedInvitees.length}/4',
                  style: TextStyle(color: subtle),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: _openInviteSheet,
                  child: const Text('Select'),
                ),
              ],
            ),
            const SizedBox(height: 8),

            if (_selectedInvitees.isNotEmpty)
              Wrap(
                spacing: 6,
                runSpacing: -6,
                children: _selectedInvitees
                    .map(
                      (u) => Chip(
                        avatar: const Icon(Icons.person, size: 18),
                        label: Text(_labelByUid[u] ?? u),
                        onDeleted: () {
                          setState(() {
                            _selectedInvitees.remove(u);
                          });
                        },
                      ),
                    )
                    .toList(),
              ),

            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.save),
                label: Text(_saving ? 'Saving…' : 'Create meeting'),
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
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search users',
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.separated(
              itemCount: filtered.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final uid = filtered[i];
                final checked = widget.isChecked(uid);
                final enabled = widget.canToggle(uid);
                final emailLabel = widget.itemBuilderLabel(uid);

                return ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Text(emailLabel), // email only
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
// Call this once from anywhere in your app (e.g., a debug button) then remove.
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
