import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sober_synq/core/theme/app_theme.dart';
import 'package:sober_synq/core/widgets/custom_background.dart';
import 'package:sober_synq/core/utils/ui_scale.dart';

import '../controllers/sober_signal_controller.dart';
import 'package:sober_synq/features/sober_events/presentation/controllers/events_portal_controller.dart';

class SoberEventsPage extends StatelessWidget {
  const SoberEventsPage({super.key});

  @override
  Widget build(BuildContext context) {
    // ✅ Re-use the SAME SoberSignalController as SoberSignalPage
    final soberSignalController = Get.isRegistered<SoberSignalController>()
        ? Get.find<SoberSignalController>()
        : Get.put(SoberSignalController(), permanent: true);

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
                        padding: EdgeInsets.all(UiScale.s(24)),
                        child: Text(
                          'No sober events are configured yet.\n\n'
                          'Events you create in the Events Portal as "Sober Event" '
                          'will appear here so members can check in via Sober Signal.',
                          style: AppTheme.bodyMedium.copyWith(
                            color: AppTheme.textSecondary,
                            fontSize: UiScale.s(14),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: EdgeInsets.fromLTRB(
                      UiScale.s(20),
                      UiScale.s(8),
                      UiScale.s(20),
                      UiScale.s(24),
                    ),
                    itemCount: events.length,
                    itemBuilder: (context, index) {
                      // e is a PortalEvent from EventsPortalController
                      final e = events[index];

                      // compare using the stored eventId from controller
                      final isCurrent =
                          soberSignalController.lastCheckedInEventId.value ==
                          e.id;

                      return Container(
                        margin: EdgeInsets.only(bottom: UiScale.s(12)),
                        padding: EdgeInsets.all(UiScale.s(16)),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceColor.withOpacity(0.95),
                          borderRadius: BorderRadius.circular(UiScale.s(18)),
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

                            // ✅ Check-in button
                            ElevatedButton(
                              // in SoberEventsPage, inside ElevatedButton
                              onPressed: isCurrent
                                  ? null
                                  : () async {
                                      await soberSignalController
                                          .checkInToPortalEvent(e);

                                      // ⬇️ after successful check-in, go back to Sober Signal page
                                      Get.back();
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
