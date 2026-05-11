// lib/features/meetings/pages/meeting_attendance_page.dart
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/models/meetings.dart';
import '../../../../core/utils/ui_scale.dart';

class MeetingAttendancePage extends StatefulWidget {
  final Meeting meeting;
  const MeetingAttendancePage({super.key, required this.meeting});

  @override
  State<MeetingAttendancePage> createState() => _MeetingAttendancePageState();
}

class _MeetingAttendancePageState extends State<MeetingAttendancePage> {
  final _db = FirebaseFirestore.instance;

  String? _ownerUid;
  List<String> _invitedUserIds = <String>[];
  bool _loadingMeta = true;
  bool _savingInvites = false;

  // NEW: check-in saving flag
  bool _savingCheckIn = false;

  // uid -> nice label (email if present; else uid)
  final Map<String, String> _labelByUid = {};

  // Optional Meet link stored on the meeting doc. If absent we use fallback.
  String? _meetLink;
  static const String _fallbackMeetLink =
      'https://meet.google.com/dkm-eknr-oor?authuser=0&hl=en';

  // stream for THIS user's invite doc under this meeting
  Stream<DocumentSnapshot<Map<String, dynamic>>>? _inviteStream;

  // NEW: image picker
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadMeta();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      _inviteStream = _db
          .collection('meetings')
          .doc(widget.meeting.id)
          .collection('invites')
          .doc(uid)
          .snapshots();
    }
  }

  // ───────────────── helpers: label cache ─────────────────
  String _labelFor(String uid) => _labelByUid[uid] ?? uid;

  Future<void> _warmLabelsForUids(List<String> uids) async {
    // fetch in chunks of 10 (whereIn limit)
    const chunk = 10;
    final toFetch = <String>{
      for (final u in uids)
        if (!_labelByUid.containsKey(u)) u,
    }.toList();

    for (var i = 0; i < toFetch.length; i += chunk) {
      final part = toFetch.sublist(
        i,
        i + chunk > toFetch.length ? toFetch.length : i + chunk,
      );
      final snap = await _db
          .collection('users')
          .where(FieldPath.documentId, whereIn: part)
          .get();

      for (final d in snap.docs) {
        final data = d.data() as Map<String, dynamic>;
        final uid = (data['uid'] ?? d.id).toString();
        final email = (data['email'] ?? '').toString().trim();
        _labelByUid[uid] = email.isNotEmpty ? email : uid;
      }

      // any missing docIds (not found in users) → fall back to uid
      for (final uid in part) {
        _labelByUid.putIfAbsent(uid, () => uid);
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _warmAllUsersOnce() async {
    // Used by the invite sheet to show everyone with email labels
    final usersSnap = await _db.collection('users').limit(500).get();
    for (final d in usersSnap.docs) {
      final data = d.data();
      final uid = (data['uid'] ?? d.id).toString();
      final email = (data['email'] ?? '').toString().trim();
      _labelByUid[uid] = email.isNotEmpty ? email : uid;
    }
    if (mounted) setState(() {});
  }

  // ───────────────── load meeting meta ─────────────────
  Future<void> _loadMeta() async {
    try {
      final snap = await _db
          .collection('meetings')
          .doc(widget.meeting.id)
          .get();
      final data = snap.data() ?? {};
      final owner = (data['ownerUid'] ?? '') as String;
      final List<dynamic>? arr = data['invitedUserIds'] as List<dynamic>?;
      final invited = arr == null
          ? <String>[]
          : arr.map((e) => e.toString()).toList();

      // read meetLink if present
      final link = (data['meetLink'] ?? '').toString().trim();
      _meetLink = link.isEmpty ? null : link;

      setState(() {
        _ownerUid = owner.isEmpty ? null : owner;
        _invitedUserIds = invited;
        _loadingMeta = false;
      });

      // warm labels for owner + invited so chips show emails
      final toWarm = <String>[];
      if (owner.isNotEmpty) toWarm.add(owner);
      toWarm.addAll(invited);
      if (toWarm.isNotEmpty) {
        await _warmLabelsForUids(toWarm);
      }
    } catch (e) {
      setState(() => _loadingMeta = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load meeting meta: $e')),
      );
    }
  }

  bool get _isOwner =>
      _ownerUid != null && _ownerUid == FirebaseAuth.instance.currentUser?.uid;

  // ───────────────── Invite management (owner) ─────────────────
  Future<void> _openInviteSheet() async {
    // Warm labels for all users so the list shows emails
    await _warmAllUsersOnce();

    final currentOwner = _ownerUid;
    // Build candidate list from the label map (populated from users)
    final candidates =
        _labelByUid.keys.where((uid) => uid != currentOwner).toList()
          ..sort((a, b) => _labelFor(a).compareTo(_labelFor(b)));

    final picked = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        final selected = {..._invitedUserIds};
        return StatefulBuilder(
          builder: (ctx, setBS) => Padding(
            // ✅ UiScale applied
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
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: candidates.length,
                      separatorBuilder: (_, __) =>
                          Divider(height: UiScale.s(1)),
                      itemBuilder: (_, i) {
                        final uid = candidates[i];
                        final checked = selected.contains(uid);
                        final atLimit = !checked && selected.length >= 4;
                        final emailLabel = _labelFor(uid);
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
                          ), // EMAIL visible
                          trailing: Transform.scale(
                            scale: UiScale.s(1.0),
                            child: Checkbox(
                              value: checked,
                              onChanged: atLimit && !checked
                                  ? null
                                  : (v) {
                                      setBS(() {
                                        if (v == true) {
                                          selected.add(uid);
                                        } else {
                                          selected.remove(uid);
                                        }
                                      });
                                    },
                            ),
                          ),
                          onTap: () {
                            if (atLimit && !checked) return;
                            setBS(() {
                              if (checked) {
                                selected.remove(uid);
                              } else {
                                selected.add(uid);
                              }
                            });
                          },
                        );
                      },
                    ),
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

    if (picked == null) return;
    // make sure we have labels for any new picks (should already be warmed)
    await _warmLabelsForUids(picked);
    await _saveInvites(picked);
  }

  Future<void> _saveInvites(List<String> picked) async {
    if (!_isOwner) return;
    setState(() => _savingInvites = true);
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw 'Not signed in';

      final meetingRef = _db.collection('meetings').doc(widget.meeting.id);

      // 1) update invitedUserIds on the meeting document
      await meetingRef.update({'invitedUserIds': picked});

      // 2) create/update per-user invite docs
      final batch = _db.batch();
      for (final userId in picked) {
        final invRef = meetingRef.collection('invites').doc(userId);
        batch.set(invRef, {
          'toUserId': userId,
          'fromUserId': uid,
          'status': 'pending',
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      await batch.commit();

      setState(() => _invitedUserIds = picked);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Invites saved.')));
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to save invites: $e')));
    } finally {
      setState(() => _savingInvites = false);
    }
  }

  // ─────────────── Invite gate helpers (for invited users) ───────────────
  bool _canAttendFromInvite(DocumentSnapshot<Map<String, dynamic>>? invSnap) {
    if (_isOwner) return true; // owners are always allowed
    if (invSnap == null || !invSnap.exists) return false;
    final status = (invSnap.data()?['status'] ?? 'pending').toString();
    return status == 'accepted';
  }

  Future<bool> ensureInviteAccepted() async {
    if (_isOwner) return true;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return false;
    final inv = await _db
        .collection('meetings')
        .doc(widget.meeting.id)
        .collection('invites')
        .doc(uid)
        .get();
    if (!inv.exists || (inv.data()?['status'] ?? 'pending') != 'accepted') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please accept the invitation first.')),
      );
      return false;
    }
    return true;
  }

  // ───────────────── Meet launcher ─────────────────
  Future<void> _openMeetLink() async {
    // sanitize
    final raw = (_meetLink != null && _meetLink!.isNotEmpty)
        ? _meetLink!
        : _fallbackMeetLink;
    final cleaned = raw.trim().replaceAll('\n', '').replaceAll(' ', '');

    // ensure scheme
    final String withScheme =
        cleaned.startsWith('http://') || cleaned.startsWith('https://')
        ? cleaned
        : 'https://$cleaned';

    final uri = Uri.parse(withScheme);

    // Try external app (preferred), then fallback to in-app webview
    final openedExternal = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!openedExternal) {
      final openedInApp = await launchUrl(
        uri,
        mode: LaunchMode.inAppBrowserView,
      );
      if (!openedInApp && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Can’t open meet link: $withScheme')),
        );
      }
    }
  }

  // ─────────────── Photo capture + upload ───────────────

  /// Opens the camera (front) and returns the captured file, or null if cancelled.
  Future<File?> _captureFacePhoto() async {
    try {
      final XFile? xfile = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );
      if (xfile == null) {
        return null; // user cancelled
      }
      return File(xfile.path);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Camera error: $e')));
      }
      return null;
    }
  }

  /// Uploads the captured photo and returns its download URL.
  Future<String?> _uploadCheckInPhoto(File file, String uid) async {
    try {
      final storage = FirebaseStorage.instance;
      final ts = DateTime.now().millisecondsSinceEpoch;
      final ref = storage
          .ref()
          .child('meeting_checkins')
          .child(widget.meeting.id)
          .child(uid)
          .child('$ts.jpg');

      final task = await ref.putFile(file);
      return await task.ref.getDownloadURL();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to upload photo: $e')));
      }
      return null;
    }
  }

  // Example hook you can call from your check-in button/flow.
  // Guard with ensureInviteAccepted() and then open Google Meet.
  Future<void> onCheckInPressed() async {
    if (_savingCheckIn) return;

    if (!await ensureInviteAccepted()) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    setState(() => _savingCheckIn = true);

    try {
      // 1) Capture face photo
      final photoFile = await _captureFacePhoto();
      if (photoFile == null) {
        // user cancelled camera
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Check-in cancelled – no photo captured.'),
            ),
          );
        }
        return;
      }

      // 2) Upload to Firebase Storage
      final photoUrl = await _uploadCheckInPhoto(photoFile, uid);
      if (photoUrl == null) {
        // upload failed, don't proceed to meet
        return;
      }

      // 3) Save attendance record with photoUrl
      await _db
          .collection('meetings')
          .doc(widget.meeting.id)
          .collection('attendance')
          .add({
            'type': 'check_in',
            'userId': uid,
            'at': FieldValue.serverTimestamp(),
            'photoUrl': photoUrl,
          });

      // 4) Open Meet link after successful check-in & photo upload
      await _openMeetLink();

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Checked in')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Check-in failed: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _savingCheckIn = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.meeting;
    final df = DateFormat('EEE, MMM d • h:mm a');

    return Scaffold(
      appBar: AppBar(
        title: Text(m.name),
        actions: [
          if (!_loadingMeta && _isOwner)
            IconButton(
              tooltip: 'Invite users',
              onPressed: _savingInvites ? null : _openInviteSheet,
              icon: const Icon(Icons.person_add_alt_1),
            ),
        ],
      ),
      body: _loadingMeta
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: _isOwner ? null : _inviteStream,
              builder: (context, inviteSnap) {
                final inviteDoc = _isOwner
                    ? null
                    : (inviteSnap.data
                          as DocumentSnapshot<Map<String, dynamic>>?);
                final canAttend = _canAttendFromInvite(inviteDoc);

                return ListView(
                  // ✅ UiScale applied
                  padding: EdgeInsets.all(UiScale.s(16)),
                  children: [
                    if (!_isOwner)
                      _InviteStatusBanner(
                        inviteSnap: inviteDoc,
                        onAccept: _acceptInvite,
                        onDecline: _declineInvite,
                      ),

                    Row(
                      children: [
                        Chip(
                          avatar: Icon(
                            m.isOnline ? Icons.wifi : Icons.place,
                            size: UiScale.s(18),
                          ),
                          label: Text(
                            m.isOnline ? 'Online' : 'In Person',
                            style: TextStyle(fontSize: UiScale.s(13.5)),
                          ),
                        ),
                        SizedBox(width: UiScale.s(8)),
                        if (!m.isOnline)
                          Chip(
                            avatar: Icon(Icons.radar, size: UiScale.s(18)),
                            label: Text(
                              '${m.radiusMeters.toStringAsFixed(0)} m radius',
                              style: TextStyle(fontSize: UiScale.s(13.5)),
                            ),
                          ),
                      ],
                    ),
                    SizedBox(height: UiScale.s(8)),
                    Text(
                      '${df.format(m.startTime)} — ${df.format(m.endTime)}',
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(fontSize: UiScale.s(14)),
                    ),
                    SizedBox(height: UiScale.s(16)),

                    if (_invitedUserIds.isNotEmpty) ...[
                      Text(
                        'Invited users',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontSize: UiScale.s(16)),
                      ),
                      SizedBox(height: UiScale.s(6)),
                      Wrap(
                        spacing: UiScale.s(6),
                        runSpacing: -UiScale.s(6),
                        children: _invitedUserIds
                            .map(
                              (u) => Chip(
                                avatar: Icon(Icons.person, size: UiScale.s(18)),
                                label: Text(
                                  _labelFor(u), // EMAIL on chip
                                  style: TextStyle(fontSize: UiScale.s(13.5)),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      SizedBox(height: UiScale.s(16)),
                    ],

                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: canAttend && !_savingCheckIn
                            ? onCheckInPressed
                            : null,
                        icon: _savingCheckIn
                            ? SizedBox(
                                height: UiScale.s(18),
                                width: UiScale.s(18),
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Icon(Icons.login, size: UiScale.s(18)),
                        label: Text(
                          _savingCheckIn ? 'Processing...' : 'Check in',
                          style: TextStyle(fontSize: UiScale.s(14)),
                        ),
                      ),
                    ),
                    SizedBox(height: UiScale.s(12)),

                    const Divider(),
                    SizedBox(height: UiScale.s(12)),
                    Text(
                      'Recent attendance events',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: UiScale.s(16),
                      ),
                    ),
                    SizedBox(height: UiScale.s(8)),

                    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: _db
                          .collection('meetings')
                          .doc(m.id)
                          .collection('attendance')
                          .orderBy('at', descending: true)
                          .limit(25)
                          .snapshots(),
                      builder: (context, snap) {
                        if (snap.connectionState == ConnectionState.waiting) {
                          return Padding(
                            padding: EdgeInsets.all(UiScale.s(12)),
                            child: const Center(
                              child: CircularProgressIndicator(),
                            ),
                          );
                        }
                        if (snap.hasError) {
                          return Text(
                            'Error: ${snap.error}',
                            style: const TextStyle(color: Colors.red),
                          );
                        }
                        final docs = snap.data?.docs ?? [];
                        if (docs.isEmpty) {
                          return const Text('No attendance events yet.');
                        }

                        // Warm labels for any unknown userIds in the list
                        final whoUids = <String>[
                          for (final d in docs)
                            (d.data()['userId'] ?? '').toString(),
                        ]..removeWhere((e) => e.isEmpty);
                        _warmLabelsForUids(whoUids);

                        return Column(
                          children: docs.map((d) {
                            final data = d.data();
                            final type = (data['type'] ?? '').toString();
                            final at = (data['at'] as Timestamp?)?.toDate();
                            final who = (data['userId'] ?? '').toString();
                            final photoUrl = (data['photoUrl'] ?? '')
                                .toString()
                                .trim();

                            return ListTile(
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: UiScale.s(8),
                                vertical: UiScale.s(2),
                              ),
                              leading: Icon(
                                type == 'check_in'
                                    ? Icons.login
                                    : type == 'check_out'
                                    ? Icons.logout
                                    : Icons.event,
                                size: UiScale.s(22),
                              ),
                              title: Text(
                                type.replaceAll('_', ' ').toUpperCase(),
                                style: TextStyle(fontSize: UiScale.s(14)),
                              ),
                              subtitle: Text(
                                [
                                  if (at != null)
                                    DateFormat.yMd().add_jm().format(at),
                                  if (who.isNotEmpty) 'by ${_labelFor(who)}',
                                ].join(' • '),
                                style: TextStyle(fontSize: UiScale.s(12.5)),
                              ),
                              trailing: photoUrl.isEmpty
                                  ? null
                                  : GestureDetector(
                                      onTap: () {
                                        showDialog(
                                          context: context,
                                          builder: (_) => Dialog(
                                            insetPadding: EdgeInsets.all(
                                              UiScale.s(20),
                                            ),
                                            child: InteractiveViewer(
                                              panEnabled: true,
                                              minScale: 1,
                                              maxScale: 4,
                                              child: ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      UiScale.s(12),
                                                    ),
                                                child: Image.network(
                                                  photoUrl,
                                                  fit: BoxFit.contain,
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(
                                          UiScale.s(50),
                                        ),
                                        child: Image.network(
                                          photoUrl,
                                          width: UiScale.s(48),
                                          height: UiScale.s(48),
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ],
                );
              },
            ),
    );
  }

  Future<void> _acceptInvite() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final uid = user.uid;
    final emailLower = (user.email ?? '').toLowerCase();

    final meetingRef = _db.collection('meetings').doc(widget.meeting.id);
    final inviteRef = meetingRef.collection('invites').doc(uid);

    // 1) update invite doc
    await inviteRef.set({
      'status': 'accepted',
      'respondedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // 2) mirror status on meeting doc so list page can filter
    final Map<String, dynamic> updates = {
      'inviteStatusByUser.$uid': 'accepted',
      'acceptedUserIds': FieldValue.arrayUnion([uid]),
      'declinedUserIds': FieldValue.arrayRemove([uid]),
    };

    if (emailLower.isNotEmpty) {
      updates['inviteStatusByEmail.$emailLower'] = 'accepted';
      updates['acceptedEmails'] = FieldValue.arrayUnion([emailLower]);
      updates['declinedEmails'] = FieldValue.arrayRemove([emailLower]);
    }

    await meetingRef.update(updates);

    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Invitation accepted')));
    }
  }

  Future<void> _declineInvite() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final uid = user.uid;
    final emailLower = (user.email ?? '').toLowerCase();

    final meetingRef = _db.collection('meetings').doc(widget.meeting.id);
    final inviteRef = meetingRef.collection('invites').doc(uid);

    // 1) update invite doc
    await inviteRef.set({
      'status': 'declined',
      'respondedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // 2) mirror status on meeting doc
    final Map<String, dynamic> updates = {
      'inviteStatusByUser.$uid': 'declined',
      'declinedUserIds': FieldValue.arrayUnion([uid]),
      'acceptedUserIds': FieldValue.arrayRemove([uid]),
    };

    if (emailLower.isNotEmpty) {
      updates['inviteStatusByEmail.$emailLower'] = 'declined';
      updates['declinedEmails'] = FieldValue.arrayUnion([emailLower]);
      updates['acceptedEmails'] = FieldValue.arrayRemove([emailLower]);
    }

    await meetingRef.update(updates);

    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Invitation declined')));
    }
  }
}

class _InviteStatusBanner extends StatelessWidget {
  const _InviteStatusBanner({
    required this.inviteSnap,
    required this.onAccept,
    required this.onDecline,
  });

  final DocumentSnapshot<Map<String, dynamic>>? inviteSnap;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    String status = 'pending';
    if (inviteSnap != null && inviteSnap!.exists) {
      status = (inviteSnap!.data()?['status'] ?? 'pending').toString();
    }

    Color bg;
    String text;
    List<Widget> actions = [];

    switch (status) {
      case 'accepted':
        bg = scheme.primaryContainer;
        text = 'You accepted this invite. You can check in.';
        break;
      case 'declined':
        bg = scheme.errorContainer;
        text = 'You declined this invite. Ask the owner to re-invite you.';
        break;
      default:
        bg = scheme.surfaceVariant;
        text = 'You have been invited to this meeting. Accept to check in.';
        actions = [
          TextButton(
            onPressed: onDecline,
            child: Text('Decline', style: TextStyle(fontSize: UiScale.s(14))),
          ),
          SizedBox(width: UiScale.s(8)),
          FilledButton(
            onPressed: onAccept,
            child: Text('Accept', style: TextStyle(fontSize: UiScale.s(14))),
          ),
        ];
    }

    return Container(
      margin: EdgeInsets.only(bottom: UiScale.s(12)),
      padding: EdgeInsets.all(UiScale.s(12)),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(UiScale.s(12)),
      ),
      child: Row(
        children: [
          Icon(Icons.mark_email_unread, size: UiScale.s(20)),
          SizedBox(width: UiScale.s(8)),
          Expanded(
            child: Text(text, style: TextStyle(fontSize: UiScale.s(14))),
          ),
          ...actions,
        ],
      ),
    );
  }
}
