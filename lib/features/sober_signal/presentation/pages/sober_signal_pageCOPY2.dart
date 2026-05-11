import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sober_synq/core/widgets/custom_background.dart';
import '../../../../core/theme/app_theme.dart';
import 'package:sober_synq/routes/app_routes.dart';

// Bottom nav + main controller
import 'package:sober_synq/core/widgets/custom_bottom_navigation.dart';
import 'package:sober_synq/core/controllers/main_app_controller.dart';

import '../controllers/sober_signal_controller.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// SOS notification controller (from FCM messages)
import '../controllers/sos_notification_controller.dart';

// 🔹 New: SOS map + chat page
import 'sos_help_page.dart';

class SoberSignalPage extends StatelessWidget {
  const SoberSignalPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Reuse existing controller if it already exists (e.g. from SoberEventsPage)
    final controller = Get.isRegistered<SoberSignalController>()
        ? Get.find<SoberSignalController>()
        : Get.put(SoberSignalController());

    // MainAppController (for bottom nav)
    final mainAppController = Get.isRegistered<MainAppController>()
        ? Get.find<MainAppController>()
        : Get.put(MainAppController());

    // SOS notification aggregator (from FCM messages)
    final sosController = Get.isRegistered<SosNotificationController>()
        ? Get.find<SosNotificationController>()
        : Get.put(SosNotificationController());

    return Scaffold(
      body: CustomBackground(
        child: SafeArea(
          child: Obx(() {
            final String lastId = controller.lastCheckedInEventId.value ?? '';
            final bool isGloballyCheckedIn =
                controller.isCheckedIn.value || lastId.isNotEmpty;

            return Stack(
              children: [
                Column(
                  children: [
                    _buildHeader(),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildStatusCard(controller, isGloballyCheckedIn),
                            const SizedBox(height: 24),
                            // small card showing which event you’re in
                            _buildCurrentCheckinCard(
                              controller,
                              isGloballyCheckedIn,
                            ),
                            const SizedBox(height: 24),
                            _buildEventSection(controller, isGloballyCheckedIn),
                            const SizedBox(height: 24),
                            _buildSosButton(controller, isGloballyCheckedIn),
                            const SizedBox(height: 24),
                            _buildIncomingSignals(context, controller),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                // Red beacon overlay
                if (controller.isBeaconActive.value)
                  IgnorePointer(
                    child: AnimatedOpacity(
                      opacity: controller.isBeaconActive.value ? 0.35 : 0.0,
                      duration: const Duration(milliseconds: 300),
                      child: Container(
                        color: Colors.redAccent.withOpacity(0.8),
                      ),
                    ),
                  ),

                // 🔹 Top-right shield bubble for SOS alerts
                Positioned(
                  top: 16,
                  right: 16,
                  child: Obx(
                    () => GestureDetector(
                      onTap: () => _showSosAlertsBottomSheet(
                        context,
                        sosController,
                        controller,
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          const Icon(
                            Icons.shield_outlined,
                            color: Colors.white70,
                            size: 28,
                          ),
                          if (sosController.hasUnread)
                            Positioned(
                              right: -2,
                              top: -2,
                              child: Container(
                                width: 11,
                                height: 11,
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          }),
        ),
      ),

      bottomNavigationBar: Obx(
        () => CustomBottomNavigation(
          currentIndex: mainAppController.currentTabIndex.value,
          onTap: (index) {
            mainAppController.changeTab(index);
            Get.back();
          },
        ),
      ),
    );
  }

  // ───────────────── HEADER ─────────────────

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          Text(
            'Sober Signal',
            style: AppTheme.headingLarge.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Spacer(),
          const Icon(Icons.shield, color: Colors.white70),
        ],
      ),
    );
  }

  // ───────── STATUS CARD ─────────

  Widget _buildStatusCard(
    SoberSignalController controller,
    bool isGloballyCheckedIn,
  ) {
    final raw = controller.statusMessage.value;
    String friendlyMessage = raw;

    if (raw.contains('permission-denied')) {
      friendlyMessage =
          'We’re having trouble loading supported events right now. '
          'You can still stay close to your supports while we restore access.';
    } else if (raw.startsWith('Error loading events')) {
      friendlyMessage =
          'We’re having trouble loading events right now. Please try again in a little while.';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor.withOpacity(0.9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFFD700), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isGloballyCheckedIn ? 'You are checked in' : 'Not checked in',
            style: AppTheme.headingMedium.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            friendlyMessage,
            style: AppTheme.bodyMedium.copyWith(color: AppTheme.textSecondary),
          ),
          if (!controller.locationPermissionGranted.value) ...[
            const SizedBox(height: 8),
            Text(
              'Location permission is required to detect events around you.',
              style: AppTheme.caption.copyWith(color: Colors.redAccent),
            ),
          ],
        ],
      ),
    );
  }

  // ───────── SMALL CARD: WHICH EVENT AM I IN? ─────────

  Widget _buildCurrentCheckinCard(
    SoberSignalController controller,
    bool isGloballyCheckedIn,
  ) {
    if (!isGloballyCheckedIn) return const SizedBox.shrink();

    // prefer portal event name; fall back to geofenced event name
    final String? portalName = controller.lastCheckedInEventName.value;
    final String eventName =
        portalName ?? controller.currentEvent.value?.name ?? 'this event';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.green.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.greenAccent, width: 1.2),
      ),
      child: Row(
        children: [
          const Icon(Icons.event_available, color: Colors.greenAccent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Checked in',
                  style: AppTheme.headingMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.greenAccent,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'You checked in to $eventName',
                  style: AppTheme.bodyMedium.copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () => controller.globalCheckOut(),
            child: const Text(
              'Check out',
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ───────── EVENT LIST / CHECK-IN (AC 8.1) ─────────

  Widget _buildEventSection(
    SoberSignalController controller,
    bool isGloballyCheckedIn,
  ) {
    if (controller.nearbyEvents.isEmpty && !isGloballyCheckedIn) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('No recognized events nearby', style: AppTheme.headingMedium),
          const SizedBox(height: 4),
          Text(
            'When you’re near a supported venue (festivals, clubs, large events), '
            'Sober Signal will let you check in.',
            style: AppTheme.bodyMedium.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: () {
              Get.toNamed(AppRoutes.soberEvents);
            },
            icon: const Icon(
              Icons.event_available_outlined,
              color: Colors.white70,
            ),
            label: Text(
              'Browse supported events',
              style: AppTheme.bodyMedium.copyWith(
                color: Colors.white,
                fontSize: 13,
              ),
            ),
          ),
        ],
      );
    }

    if (controller.isCheckingIn.value && controller.nearbyEvents.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Nearby events', style: AppTheme.headingMedium),
        const SizedBox(height: 12),
        ...controller.nearbyEvents.map(
          (event) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor.withOpacity(0.95),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: controller.currentEvent.value?.id == event.id
                      ? Colors.greenAccent
                      : Colors.white24,
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.name,
                          style: AppTheme.headingMedium.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          event.description,
                          style: AppTheme.bodyMedium.copyWith(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: controller.isCheckingIn.value
                        ? null
                        : () => controller.checkInToEvent(event),
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          controller.currentEvent.value?.id == event.id
                          ? Colors.greenAccent
                          : AppTheme.accentPurple,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: Text(
                      controller.currentEvent.value?.id == event.id
                          ? 'Checked In'
                          : 'Check In',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ───────── SOS BUTTON (AC 8.2 & 8.3) ─────────

  Widget _buildSosButton(
    SoberSignalController controller,
    bool isGloballyCheckedIn,
  ) {
    final enabled =
        isGloballyCheckedIn &&
        controller.locationPermissionGranted.value &&
        !controller.isSendingSOS.value;

    return Column(
      children: [
        Text(
          'One-Tap SOS',
          style: AppTheme.headingMedium.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Center(
          child: GestureDetector(
            onTap: enabled
                ? () => _showSosDialog(controller: controller)
                : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: enabled ? Colors.redAccent : Colors.grey.shade700,
                boxShadow: enabled
                    ? [
                        BoxShadow(
                          color: Colors.redAccent.withOpacity(0.7),
                          blurRadius: 24,
                          spreadRadius: 4,
                        ),
                      ]
                    : [],
              ),
              child: Center(
                child: controller.isSendingSOS.value
                    ? const CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      )
                    : Text(
                        'SOS',
                        style: AppTheme.headingLarge.copyWith(
                          fontSize: 40,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          enabled
              ? 'Tap once to broadcast your location to sober allies checked into this event.'
              : 'Check into an event and allow location to enable SOS.',
          textAlign: TextAlign.center,
          style: AppTheme.caption.copyWith(color: AppTheme.textSecondary),
        ),
      ],
    );
  }

  void _showSosDialog({required SoberSignalController controller}) {
    final textCtrl = TextEditingController();

    Get.dialog(
      AlertDialog(
        backgroundColor: const Color(0xFF151521),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Send SOS', style: AppTheme.headingMedium),
        content: TextField(
          controller: textCtrl,
          maxLines: 3,
          style: AppTheme.bodyMedium,
          decoration: const InputDecoration(
            hintText: 'Optional: describe what you need help with',
            hintStyle: TextStyle(color: Colors.white54),
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: Get.back, child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final msg = textCtrl.text.trim();
              Get.back();
              await controller.triggerSOS(
                customMessage: msg.isEmpty ? null : msg,
              );
            },
            child: const Text('Send SOS'),
          ),
        ],
      ),
    );
  }

  // ───────── INCOMING SOS LIST (AC 8.4 UI) ─────────

  Widget _buildIncomingSignals(
    BuildContext context,
    SoberSignalController controller,
  ) {
    if (!controller.isCheckedIn.value) return const SizedBox.shrink();

    if (controller.activeSignals.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Distress Signals', style: AppTheme.headingMedium),
          const SizedBox(height: 4),
          Text(
            'If anyone at this event sends an SOS, you’ll see it here and via push notification.',
            style: AppTheme.bodyMedium.copyWith(
              fontSize: 13,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Distress Signals (nearby)', style: AppTheme.headingMedium),
        const SizedBox(height: 8),
        ...controller.activeSignals.map(
          (signal) => Card(
            color: AppTheme.surfaceColor.withOpacity(0.95),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Colors.redAccent, width: 0.7),
            ),
            child: ListTile(
              title: Text(
                signal.senderName ?? 'Sober ally needs support',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                signal.message ??
                    'Tap to view approximate location and move towards them safely.',
                style: AppTheme.bodyMedium.copyWith(fontSize: 13),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.check_circle, color: Colors.greenAccent),
                onPressed: () => controller.markSignalResolved(signal),
              ),
              onTap: () {
                _showSignalDetailSheet(context, signal);
              },
            ),
          ),
        ),
      ],
    );
  }

  /// Bottom sheet for a specific SOS (location + chat)
  void _showSignalDetailSheet(BuildContext context, SosSignal signal) {
    final textCtrl = TextEditingController();
    final firestore = FirebaseFirestore.instance;
    final auth = FirebaseAuth.instance;

    final messagesQuery = firestore
        .collection('sober_events')
        .doc(signal.eventId)
        .collection('sos_signals')
        .doc(signal.id)
        .collection('messages')
        .orderBy('createdAt', descending: true);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF151521),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;

        return Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset),
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.65,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Drag handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),

                // Sender + basic info
                Text(
                  signal.senderName ?? 'Sober ally',
                  style: AppTheme.headingMedium.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Needs support at this event.',
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),

                // Location + original note
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white10),
                    color: AppTheme.surfaceColor.withOpacity(0.95),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Location (approx.)',
                        style: AppTheme.caption.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Lat: ${signal.latitude.toStringAsFixed(5)}, '
                        'Lng: ${signal.longitude.toStringAsFixed(5)}',
                        style: AppTheme.bodyMedium,
                      ),
                      if (signal.message != null &&
                          signal.message!.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Their note:',
                          style: AppTheme.caption.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(signal.message!, style: AppTheme.bodyMedium),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 16),
                Text(
                  'Chat with this ally',
                  style: AppTheme.headingMedium.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 8),

                // Chat messages
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: messagesQuery.snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final docs = snapshot.data?.docs ?? [];

                      if (docs.isEmpty) {
                        return Center(
                          child: Text(
                            'Send a first message to let them know you’re here.',
                            style: AppTheme.bodyMedium.copyWith(
                              color: AppTheme.textSecondary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        );
                      }

                      return ListView.builder(
                        reverse: true,
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final data =
                              docs[index].data() as Map<String, dynamic>;
                          final fromName = data['fromName'] ?? 'Ally';
                          final text = data['text'] ?? '';
                          final fromUid = data['fromUid'] ?? '';
                          final isMe = auth.currentUser?.uid == fromUid;

                          return Align(
                            alignment: isMe
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.symmetric(
                                vertical: 4,
                                horizontal: 4,
                              ),
                              padding: const EdgeInsets.symmetric(
                                vertical: 8,
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: isMe
                                    ? AppTheme.accentPurple
                                    : Colors.white10,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (!isMe)
                                    Text(
                                      fromName,
                                      style: AppTheme.caption.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  if (!isMe) const SizedBox(height: 2),
                                  Text(text, style: AppTheme.bodyMedium),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),

                const SizedBox(height: 8),

                // Input field
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: textCtrl,
                        minLines: 1,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText: 'Send a message…',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.send),
                      onPressed: () async {
                        final text = textCtrl.text.trim();
                        if (text.isEmpty) return;

                        final user = auth.currentUser;
                        if (user == null) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(
                              content: Text('You must be logged in to chat.'),
                            ),
                          );
                          return;
                        }

                        String fromName = 'You';
                        try {
                          final userDoc = await firestore
                              .collection('users')
                              .doc(user.uid)
                              .get();
                          if (userDoc.exists) {
                            final data = userDoc.data() as Map<String, dynamic>;
                            fromName = data['displayName'] ?? fromName;
                          }
                        } catch (_) {}

                        await firestore
                            .collection('sober_events')
                            .doc(signal.eventId)
                            .collection('sos_signals')
                            .doc(signal.id)
                            .collection('messages')
                            .add({
                              'fromUid': user.uid,
                              'fromName': fromName,
                              'text': text,
                              'createdAt': FieldValue.serverTimestamp(),
                            });

                        textCtrl.clear();
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// 🔹 Global SOS alerts bottom sheet (from SosNotificationController)
  void _showSosAlertsBottomSheet(
    BuildContext context,
    SosNotificationController controller,
    SoberSignalController _signalController, // unused but kept for future
  ) {
    if (controller.alerts.isEmpty) {
      Get.snackbar('SOS Alerts', 'No SOS alerts right now.');
      return;
    }

    controller.markAllRead();

    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: const BoxDecoration(
          color: Colors.black87,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 4,
              width: 40,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const Text(
              'SOS alerts',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Obx(
              () => SizedBox(
                height: 260,
                child: ListView.builder(
                  itemCount: controller.alerts.length,
                  itemBuilder: (context, index) {
                    final alert = controller.alerts[index];
                    return ListTile(
                      leading: const Icon(Icons.sos, color: Colors.redAccent),
                      title: Text(
                        alert.eventName,
                        style: const TextStyle(color: Colors.white),
                      ),
                      subtitle: const Text(
                        'Tap to view SOS map & chat',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      onTap: () {
                        Get.back(); // close bottom sheet

                        // 🔹 Navigate directly to SosHelpPage with map + chat
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => SosHelpPage(
                              eventId: alert.eventId,
                              signalId: alert.signalId, // <-- IMPORTANT
                              lat: alert.lat,
                              lng: alert.lng,
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }
}
