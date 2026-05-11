import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sober_synq/core/theme/app_theme.dart';
import 'package:sober_synq/core/widgets/custom_background.dart';

import '../controllers/sober_signal_controller.dart';
import 'package:sober_synq/features/sober_events/presentation/controllers/events_portal_controller.dart';

// 👇 new imports
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';

class SoberEventsPage extends StatelessWidget {
  const SoberEventsPage({super.key});

  // ───────────────── helper: get current position ─────────────────
  Future<Position?> _getCurrentPosition() async {
    // Check if location services are enabled
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      Get.snackbar(
        'Location disabled',
        'Please enable location services to check in.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return null;
    }

    // Check permission
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        Get.snackbar(
          'Permission denied',
          'Location permission is required to check in.',
          snackPosition: SnackPosition.BOTTOM,
        );
        return null;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      Get.snackbar(
        'Permission denied',
        'Location permission is permanently denied. '
            'Please enable it from Settings.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return null;
    }

    // Get the actual position
    return Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  // ───────────────── helper: full check-in flow ─────────────────
  Future<void> _handleCheckIn({
    required dynamic event, // PortalEvent, kept dynamic to avoid type mismatch
    required SoberSignalController soberSignalController,
  }) async {
    try {
      // Ensure user is logged in
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        Get.snackbar(
          'Not signed in',
          'You need to be signed in to check in.',
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }

      // Get location
      final position = await _getCurrentPosition();
      if (position == null) return; // user cancelled / permission failed

      // Save check-in to Firestore (top-level collection)
      await FirebaseFirestore.instance.collection('event_checkins').add({
        'uid': user.uid,
        'eventName': event.name,
        'eventLocation': event.location,
        'eventType': event.type,
        'isSober': true, // this page only lists sober-classified events
        'checkedInAt': FieldValue.serverTimestamp(),
        'location': {
          'lat': position.latitude,
          'lng': position.longitude,
          'accuracy': position.accuracy,
        },
      });

      // Call your existing logic (sets currentEvent, etc.)
      await soberSignalController.checkInToEvent(event);

      Get.back(); // go back to Sober Signal page
      Get.snackbar(
        'Checked in',
        'You checked into ${event.name}',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar(
        'Check-in failed',
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Controller used for check-in + current event state
    final soberSignalController = Get.isRegistered<SoberSignalController>()
        ? Get.find<SoberSignalController>()
        : Get.put(SoberSignalController());

    // Controller that owns the created events (same as EventsListPage)
    final eventsPortalController = Get.isRegistered<EventsPortalController>()
        ? Get.find<EventsPortalController>()
        : Get.put(EventsPortalController());

    return Scaffold(
      body: CustomBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: Obx(() {
                  // Use the same list as EventsListPage(showSober: true)
                  final events = eventsPortalController.soberEvents;

                  if (events.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'No sober events are configured yet.\n\n'
                          'Events you create in the Events Portal as "Sober Event" '
                          'will appear here so members can check in via Sober Signal.',
                          style: AppTheme.bodyMedium.copyWith(
                            color: AppTheme.textSecondary,
                            fontSize: 14,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    itemCount: events.length,
                    itemBuilder: (context, index) {
                      // e is a PortalEvent
                      final e = events[index];

                      // Compare by name to decide "current"
                      final isCurrent =
                          soberSignalController.currentEvent.value?.name ==
                          e.name;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceColor.withOpacity(0.95),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isCurrent
                                ? Colors.greenAccent
                                : Colors.white24,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            // Event details (mirrors EventsListPage)
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    e.name,
                                    style: AppTheme.headingMedium.copyWith(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    e.location,
                                    style: AppTheme.bodyMedium.copyWith(
                                      fontSize: 13,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    e.type,
                                    style: AppTheme.caption.copyWith(
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),

                            // Check-in button
                            ElevatedButton(
                              onPressed: isCurrent
                                  ? null
                                  : () async {
                                      await _handleCheckIn(
                                        event: e,
                                        soberSignalController:
                                            soberSignalController,
                                      );
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isCurrent
                                    ? Colors.greenAccent
                                    : AppTheme.accentPurple,
                                foregroundColor: Colors.black,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                              child: Text(
                                isCurrent ? 'Checked In' : 'Check In',
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: Get.back,
            child: const Icon(Icons.arrow_back, color: Colors.white),
          ),
          const SizedBox(width: 8),
          Text(
            'Supported Events',
            style: AppTheme.headingLarge.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
