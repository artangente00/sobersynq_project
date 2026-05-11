import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sober_synq/core/theme/app_theme.dart';
import 'package:sober_synq/core/widgets/custom_background.dart';
import 'package:sober_synq/core/utils/ui_scale.dart';

import '../controllers/events_portal_controller.dart';

class EventsListPage extends StatelessWidget {
  final bool showSober; // true = Sober Events, false = Non-Sober

  const EventsListPage({super.key, required this.showSober});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<EventsPortalController>();

    return Scaffold(
      body: CustomBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: Obx(() {
                  final events = showSober
                      ? controller.soberEvents
                      : controller.nonSoberEvents;

                  if (events.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: EdgeInsets.all(UiScale.s(24)),
                        child: Text(
                          showSober
                              ? 'No sober events created yet.\n\nUse the + button in Events Portal to add one.'
                              : 'No non-sober events created yet.\n\nUse the + button in Events Portal to add one.',
                          textAlign: TextAlign.center,
                          style: AppTheme.bodyMedium.copyWith(
                            color: AppTheme.textSecondary,
                            fontSize: UiScale.s(13),
                          ),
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
                    itemBuilder: (_, i) {
                      final e = events[i];
                      return Container(
                        margin: EdgeInsets.only(bottom: UiScale.s(12)),
                        padding: EdgeInsets.all(UiScale.s(14)),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceColor.withOpacity(0.95),
                          borderRadius: BorderRadius.circular(UiScale.s(16)),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.25),
                          ),
                        ),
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
            showSober ? 'Sober Events' : 'Non-Sober Events',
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
