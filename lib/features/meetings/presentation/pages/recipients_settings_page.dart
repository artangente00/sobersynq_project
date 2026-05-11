// lib/features/meetings/pages/recipients_settings_page.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/utils/ui_scale.dart';

import '../../../../core/services/firebase_auth_service.dart';
import '../../../../core/services/firestore_service.dart';
import '../../../../core/models/recipient_contact.dart';

class RecipientsController extends GetxController {
  RecipientsController({required this.auth, required this.firestore});

  final FirebaseAuthService auth;
  final FirestoreService firestore;

  // Fixed roles required by AC 5.3
  final List<String> roles = const ['judge', 'po', 'sponsor', 'counselor'];

  Stream<List<RecipientContact>> streamMyRecipients() {
    final uid = auth.currentUser?.uid;
    if (uid == null) return Stream<List<RecipientContact>>.empty();
    return firestore.streamRecipients(uid);
  }

  Future<void> saveRecipient({
    required String role,
    required String name,
    required String email,
    required String phone,
  }) async {
    final uid = auth.currentUser?.uid;
    if (uid == null) {
      Get.snackbar('Auth', 'You must be signed in.');
      return;
    }

    if (!roles.contains(role)) {
      Get.snackbar('Recipients', 'Invalid role: $role');
      return;
    }

    // Basic validation
    if (name.trim().isEmpty) {
      Get.snackbar('Recipients', 'Name is required for ${role.toUpperCase()}.');
      return;
    }
    if (!_isValidEmail(email)) {
      Get.snackbar(
        'Recipients',
        'Please enter a valid email for ${role.toUpperCase()}.',
      );
      return;
    }

    await firestore.upsertRecipient(
      uid: uid,
      role: role,
      name: name.trim(),
      email: email.trim(),
      phone: phone.trim(),
    );

    Get.snackbar('Recipients', 'Saved ${role.toUpperCase()}');
  }

  Future<void> deleteRecipient(String role) async {
    final uid = auth.currentUser?.uid;
    if (uid == null) return;
    await firestore.deleteRecipient(uid: uid, role: role);
    Get.snackbar('Recipients', 'Removed ${role.toUpperCase()}');
  }

  // ——— helpers ———
  static bool _isValidEmail(String v) {
    final re = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    return re.hasMatch(v.trim());
  }
}

class RecipientsSettingsPage extends StatelessWidget {
  const RecipientsSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.put(
      RecipientsController(
        auth: Get.find<FirebaseAuthService>(),
        firestore: Get.find<FirestoreService>(),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Report Recipients',
          style: TextStyle(fontSize: UiScale.s(16)),
        ),
      ),
      body: StreamBuilder<List<RecipientContact>>(
        stream: c.streamMyRecipients(),
        builder: (context, snap) {
          final data = snap.data ?? const <RecipientContact>[];
          final byRole = {
            for (final r in c.roles) r: null as RecipientContact?,
          };
          for (final rc in data) {
            if (byRole.containsKey(rc.role)) byRole[rc.role] = rc;
          }

          return ListView(
            padding: EdgeInsets.all(UiScale.s(16)),
            children: [
              const _HeaderNote(),
              SizedBox(height: UiScale.s(12)),

              // Four tiles, one per role
              ...c.roles.map((role) {
                final rc = byRole[role];
                return _RecipientTile(
                  role: role,
                  existing: rc,
                  onSave: (name, email, phone) => c.saveRecipient(
                    role: role,
                    name: name,
                    email: email,
                    phone: phone,
                  ),
                  onDelete: rc == null ? null : () => c.deleteRecipient(role),
                );
              }),

              SizedBox(height: UiScale.s(24)),
              const _SecurityNote(),
            ],
          );
        },
      ),
    );
  }
}

// ———————————————————————————————————————————————————————————————
// UI pieces
// ———————————————————————————————————————————————————————————————

class _HeaderNote extends StatelessWidget {
  const _HeaderNote();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      color: scheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(UiScale.s(14)),
      ),
      child: Padding(
        padding: EdgeInsets.all(UiScale.s(12)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.mail_outline, size: UiScale.s(20)),
            SizedBox(width: UiScale.s(12)),
            Expanded(
              child: Text(
                'Add up to 4 contacts (Judge, PO, Sponsor, Counselor). '
                'We’ll email your weekly attendance report to these recipients.',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontSize: UiScale.s(13.5)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SecurityNote extends StatelessWidget {
  const _SecurityNote();

  @override
  Widget build(BuildContext context) {
    return Text(
      'Security: Only you (signed-in user) can view/edit these contacts. '
      'We store name, email, and optional phone. You can remove them anytime.',
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: Colors.blueGrey,
        fontSize: UiScale.s(12),
        height: 1.25,
      ),
    );
  }
}

class _RecipientTile extends StatefulWidget {
  const _RecipientTile({
    required this.role,
    required this.existing,
    required this.onSave,
    this.onDelete,
  });

  final String role; // 'judge' | 'po' | 'sponsor' | 'counselor'
  final RecipientContact? existing;
  final Future<void> Function(String name, String email, String phone) onSave;
  final VoidCallback? onDelete;

  @override
  State<_RecipientTile> createState() => _RecipientTileState();
}

class _RecipientTileState extends State<_RecipientTile> {
  late final name = TextEditingController(text: widget.existing?.name ?? '');
  late final email = TextEditingController(text: widget.existing?.email ?? '');
  late final phone = TextEditingController(text: widget.existing?.phone ?? '');

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final has = widget.existing != null;
    final label = widget.role.toUpperCase();
    final scheme = Theme.of(context).colorScheme;

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(UiScale.s(12)),
    );

    return Card(
      margin: EdgeInsets.only(bottom: UiScale.s(12)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(UiScale.s(16)),
      ),
      child: Padding(
        padding: EdgeInsets.all(UiScale.s(12)),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  has ? Icons.verified_user : Icons.person_add_alt_1,
                  size: UiScale.s(20),
                  color: scheme.primary,
                ),
                SizedBox(width: UiScale.s(8)),
                Text(
                  '$label Recipient',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: UiScale.s(15),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                if (widget.onDelete != null)
                  IconButton(
                    tooltip: 'Remove $label',
                    icon: Icon(Icons.delete_outline, size: UiScale.s(20)),
                    onPressed: widget.onDelete,
                  ),
              ],
            ),
            SizedBox(height: UiScale.s(8)),
            TextField(
              controller: name,
              textInputAction: TextInputAction.next,
              style: TextStyle(fontSize: UiScale.s(14)),
              decoration: InputDecoration(
                labelText: 'Full name',
                labelStyle: TextStyle(fontSize: UiScale.s(13)),
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: UiScale.s(12),
                  vertical: UiScale.s(12),
                ),
                border: inputBorder,
                enabledBorder: inputBorder,
                focusedBorder: inputBorder.copyWith(
                  borderSide: BorderSide(color: scheme.primary, width: 1.4),
                ),
              ),
            ),
            SizedBox(height: UiScale.s(8)),
            TextField(
              controller: email,
              textInputAction: TextInputAction.next,
              keyboardType: TextInputType.emailAddress,
              style: TextStyle(fontSize: UiScale.s(14)),
              decoration: InputDecoration(
                labelText: 'Email',
                hintText: 'name@example.com',
                hintStyle: TextStyle(fontSize: UiScale.s(13)),
                labelStyle: TextStyle(fontSize: UiScale.s(13)),
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: UiScale.s(12),
                  vertical: UiScale.s(12),
                ),
                border: inputBorder,
                enabledBorder: inputBorder,
                focusedBorder: inputBorder.copyWith(
                  borderSide: BorderSide(color: scheme.primary, width: 1.4),
                ),
              ),
            ),
            SizedBox(height: UiScale.s(8)),
            TextField(
              controller: phone,
              textInputAction: TextInputAction.done,
              keyboardType: TextInputType.phone,
              style: TextStyle(fontSize: UiScale.s(14)),
              decoration: InputDecoration(
                labelText: 'Phone (optional)',
                hintText: '+1 555 123 4567',
                hintStyle: TextStyle(fontSize: UiScale.s(13)),
                labelStyle: TextStyle(fontSize: UiScale.s(13)),
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: UiScale.s(12),
                  vertical: UiScale.s(12),
                ),
                border: inputBorder,
                enabledBorder: inputBorder,
                focusedBorder: inputBorder.copyWith(
                  borderSide: BorderSide(color: scheme.primary, width: 1.4),
                ),
              ),
            ),
            SizedBox(height: UiScale.s(10)),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: Icon(Icons.save, size: UiScale.s(18)),
                label: Text('Save', style: TextStyle(fontSize: UiScale.s(14))),
                style: FilledButton.styleFrom(
                  padding: EdgeInsets.symmetric(
                    vertical: UiScale.s(12),
                    horizontal: UiScale.s(14),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(UiScale.s(12)),
                  ),
                ),
                onPressed: () =>
                    widget.onSave(name.text, email.text, phone.text),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
