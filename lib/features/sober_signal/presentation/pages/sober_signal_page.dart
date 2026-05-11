import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sober_synq/core/utils/ui_scale.dart';
import 'package:sober_synq/models/event_model.dart';
import 'package:sober_synq/services/event_service.dart';
import 'package:sober_synq/widgets/event_card.dart';
import 'package:sober_synq/screens/event_detail_screen.dart';
import 'package:sober_synq/core/services/firebase_auth_service.dart';
import 'package:sober_synq/core/widgets/custom_bottom_navigation.dart';
import 'package:sober_synq/core/controllers/main_app_controller.dart';
import '../controllers/sober_signal_controller.dart';
import '../controllers/sos_notification_controller.dart';
import 'sos_help_page.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

class SoberSignalPage extends StatelessWidget {
  final EventModel? plannerEvent;

  const SoberSignalPage({super.key, this.plannerEvent});

  static const Color _bg = Color(0xFF0D0C0B);
  static const Color _bg2 = Color(0xFF141311);
  static const Color _bg3 = Color(0xFF1C1A17);
  static const Color _border = Color(0x12FFFFFF);
  static const Color _borderMd = Color(0x1FFFFFFF);
  static const Color _signal = Color(0xFFFF5C1A);
  static const Color _signalDim = Color(0xFFCC4A14);
  static const Color _text = Color(0xFFF2EFE8);
  static const Color _text2 = Color(0xFFA8A49C);
  static const Color _text3 = Color(0xFF5E5B55);
  static const Color _green = Color(0xFF2ECC8A);
  static const Color _greenText = Color(0xFF1AA86E);
  static const Color _blue = Color(0xFF4A9EFF);
  static const String _starSvg = r'''
<svg width="28" height="28" viewBox="0 0 28 28" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M14 3L17.5 12H26L19.5 17.5L22.5 26L14 21L5.5 26L8.5 17.5L2 12H10.5Z" fill="white"/>
</svg>
''';

  static const String _checkSvg = r'''
<svg width="16" height="16" viewBox="0 0 16 16" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M3 8L7 12L13 5" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''';

  static const String _checkMiniSvg = r'''
<svg width="10" height="10" viewBox="0 0 10 10" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M2 5L4 7L8 3" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''';

  static const String _compassSvg = r'''
<svg width="56" height="56" viewBox="0 0 56 56" xmlns="http://www.w3.org/2000/svg">
  <circle cx="28" cy="28" r="26" fill="none" stroke="rgba(255,255,255,0.07)" stroke-width="0.5"/>
  <text x="28" y="11" text-anchor="middle" font-size="7" fill="#5E5B55" font-family="DM Mono">N</text>
  <text x="28" y="52" text-anchor="middle" font-size="7" fill="#5E5B55" font-family="DM Mono">S</text>
  <text x="51" y="31" text-anchor="middle" font-size="7" fill="#5E5B55" font-family="DM Mono">E</text>
  <text x="5" y="31" text-anchor="middle" font-size="7" fill="#5E5B55" font-family="DM Mono">W</text>
  <polygon points="28,8 31,28 28,26 25,28" fill="#FF5C1A"/>
  <polygon points="28,48 31,28 28,30 25,28" fill="rgba(255,255,255,0.12)"/>
</svg>
''';

  static const String _successSvg = r'''
<svg width="32" height="32" viewBox="0 0 32 32" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M6 17L13 24L26 10" stroke="#2ECC8A" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''';

  @override
  Widget build(BuildContext context) {
    final controller = Get.isRegistered<SoberSignalController>()
        ? Get.find<SoberSignalController>()
        : Get.put(SoberSignalController());

    final mainAppController = Get.isRegistered<MainAppController>()
        ? Get.find<MainAppController>()
        : Get.put(MainAppController());

    final sosController = Get.isRegistered<SosNotificationController>()
        ? Get.find<SosNotificationController>()
        : Get.put(SosNotificationController());

    if (plannerEvent != null &&
        controller.lastCheckedInEventId.value != plannerEvent!.id) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.checkInToPlannerEvent(plannerEvent!);
      });
    }

    final canGoBack = Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: _bg,
      body: Container(
        decoration: const BoxDecoration(color: _bg),
        child: SafeArea(
          child: DefaultTextStyle(
            style: GoogleFonts.dmSans(color: _text),
            child: Obx(() {
              final String lastId =
                  controller.lastCheckedInEventId.value ?? '';
              final bool isCheckedIn =
                  controller.isCheckedIn.value || lastId.isNotEmpty;

              final String eventName = plannerEvent?.title ??
                  controller.lastCheckedInEventName.value ??
                  controller.currentEvent.value?.name ??
                  'Event';

              final String eventLocation = plannerEvent?.location ??
                  controller.currentEvent.value?.description ??
                  '';
              final DateTime? eventDate = plannerEvent?.date;

              final String eventStyle =
                  plannerEvent?.eventStyle ?? 'Sober-Friendly';

              final String eventId = plannerEvent?.id ??
                  controller.lastCheckedInEventId.value ??
                  controller.currentEvent.value?.id ??
                  '';

              return Column(
                children: [
                  _buildHeader(context, canGoBack, sosController, controller),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        UiScale.s(20),
                        UiScale.s(8),
                        UiScale.s(20),
                        UiScale.s(32),
                      ),
                      child: _buildRequesterFlow(
                        context: context,
                        controller: controller,
                        isCheckedIn: isCheckedIn,
                        eventName: eventName,
                        eventLocation: eventLocation,
                        eventStyle: eventStyle,
                        eventDate: eventDate,
                        eventId: eventId,
                        plannerEvent: plannerEvent,
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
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

  Widget _buildHeader(
    BuildContext context,
    bool showBackButton,
    SosNotificationController sosController,
    SoberSignalController controller,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          if (showBackButton)
            InkWell(
              onTap: () => Navigator.of(context).pop(),
              borderRadius: BorderRadius.circular(UiScale.s(12)),
              child: Container(
                width: UiScale.s(40),
                height: UiScale.s(40),
                alignment: Alignment.center,
                child: Icon(
                  Icons.arrow_back_ios_new,
                  color: Colors.white,
                  size: UiScale.s(20),
                ),
              ),
            ),
          if (showBackButton) const SizedBox(width: 8),
          Text(
            'Sober Signal',
            style: const TextStyle(
              color: _text,
              fontSize: 24,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.3,
            ),
          ),
          const Spacer(),
          GestureDetector(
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
                  color: _text2,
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
        ],
      ),
    );
  }

  Widget _buildRequesterFlow({
    required BuildContext context,
    required SoberSignalController controller,
    required bool isCheckedIn,
    required String eventName,
    required String eventLocation,
    required String eventStyle,
    required DateTime? eventDate,
    required String eventId,
    required EventModel? plannerEvent,
  }) {
    if (controller.activeSignalStatus.value == 'resolved' &&
        controller.requesterStep.value < 5) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.requesterStep.value = 5;
      });
    }
    if (controller.requesterStep.value == 3 &&
        controller.responderCount.value > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.markResponderArrived();
      });
    }

    switch (controller.requesterStep.value) {
      case 2:
        return _screenConfirm(controller, eventName);
      case 3:
        return _screenBroadcast(controller, eventName);
      case 4:
        return _screenArriving(controller);
      case 5:
        return _screenResolved(context, controller);
      default:
        return _screenCheckedIn(
          context: context,
          controller: controller,
          isCheckedIn: isCheckedIn,
          eventName: eventName,
          eventLocation: eventLocation,
          eventStyle: eventStyle,
          eventDate: eventDate,
          eventId: eventId,
          plannerEvent: plannerEvent,
        );
    }
  }

  Widget _screenCheckedIn({
    required BuildContext context,
    required SoberSignalController controller,
    required bool isCheckedIn,
    required String eventName,
    required String eventLocation,
    required String eventStyle,
    required DateTime? eventDate,
    required String eventId,
    required EventModel? plannerEvent,
  }) {
    if (!isCheckedIn) {
      return _screenNotCheckedIn(
        context: context,
        controller: controller,
        eventName: eventName,
        eventLocation: eventLocation,
        eventStyle: eventStyle,
        eventDate: eventDate,
        plannerEvent: plannerEvent,
      );
    }

    final meta = [
      if (eventLocation.isNotEmpty) eventLocation,
      if (eventDate != null) _timeAgo(eventDate),
    ].join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (eventName.isNotEmpty)
          Text(
            eventName.toUpperCase(),
            style: GoogleFonts.dmMono(
              color: _text3,
              fontSize: 10,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w500,
            ),
          ),
        const SizedBox(height: 6),
        Text(
          'You\'re checked in',
          style: const TextStyle(
            color: _text,
            fontSize: 18,
            fontWeight: FontWeight.w500,
            letterSpacing: -0.3,
          ),
        ),
        if (meta.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            meta,
            style: const TextStyle(
              color: _text3,
              fontSize: 12,
            ),
          ),
        ],
        const SizedBox(height: 14),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _pill(
              'Checked in',
              style: _PillStyle.checked,
              leading: SvgPicture.string(
                _checkSvg,
                width: 10,
                height: 10,
                colorFilter: const ColorFilter.mode(_green, BlendMode.srcIn),
              ),
            ),
            _pill('Sober-Friendly', style: _PillStyle.neutral),
            if (eventStyle.isNotEmpty)
              _pill(eventStyle, style: _PillStyle.neutral),
          ],
        ),
        const SizedBox(height: 16),
        _nearbyMembersCard(eventId),
        const SizedBox(height: 16),
        Center(
          child: Column(
            children: [
              _SignalBeacon(
                enabled: controller.locationPermissionGranted.value &&
                    !controller.isSendingSOS.value,
                isLoading: controller.isSendingSOS.value,
                onTap: controller.locationPermissionGranted.value
                    ? controller.openConfirm
                    : null,
                color: _signal,
                label: 'SOBER SIGNAL',
              ),
              const SizedBox(height: 8),
              const Text(
                'tap to request in-person support',
                style: TextStyle(color: _text3, fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: controller.globalCheckOut,
            style: TextButton.styleFrom(foregroundColor: _text3),
            child: const Text('Check out'),
          ),
        ),
      ],
    );
  }

  Widget _screenNotCheckedIn({
    required BuildContext context,
    required SoberSignalController controller,
    required String eventName,
    required String eventLocation,
    required String eventStyle,
    required DateTime? eventDate,
    required EventModel? plannerEvent,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (plannerEvent == null) _plannerEventsSection(context, controller),
        if (plannerEvent == null) const SizedBox(height: 16),
      ],
    );
  }

  Widget _screenConfirm(SoberSignalController controller, String eventName) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'CONFIRM ACTIVATION',
          style: GoogleFonts.dmMono(
            color: _text3,
            letterSpacing: 1.2,
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Activate Sober Signal?',
          style: TextStyle(
            color: _text,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Nearby sober members will be alerted. You stay completely anonymous — only your approximate location is shared.',
          style: TextStyle(
            color: _text2,
            fontSize: 12,
            height: 1.6,
          ),
        ),
        const SizedBox(height: 14),
        _alertPreviewCard(eventName),
        const SizedBox(height: 12),
        _whatHappensCard(),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: controller.activateSignal,
            style: ElevatedButton.styleFrom(
              backgroundColor: _signal,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text('Activate — I need support'),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: controller.resetSignalFlow,
            style: OutlinedButton.styleFrom(
              foregroundColor: _text3,
              side: BorderSide(color: _border),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text('Go back'),
          ),
        ),
      ],
    );
  }

  Widget _screenBroadcast(SoberSignalController controller, String eventName) {
    final responding = controller.responderCount.value;
    final notified = controller.notifiedCount.value;
    return Column(
      children: [
        Text(
          'SIGNAL BROADCASTING',
          style: GoogleFonts.dmMono(
            color: _signal,
            letterSpacing: 1.2,
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Alerting ${notified.toString()} nearby members',
          style: const TextStyle(
            color: _text,
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '$eventName · right now',
          style: const TextStyle(color: _text3, fontSize: 11),
        ),
        const SizedBox(height: 16),
        _SignalBeacon(
          enabled: false,
          isLoading: false,
          onTap: null,
          color: _signal,
          label: 'BEACON',
          showPulse: true,
          size: 110,
        ),
        const SizedBox(height: 16),
        _broadcastingStats(controller),
        const SizedBox(height: 12),
        if (responding > 0)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: controller.resolveSignalFlow,
              style: ElevatedButton.styleFrom(
                backgroundColor: _green.withValues(alpha: 0.12),
                foregroundColor: _green,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text('Crisis resolved — I\'m okay'),
            ),
          ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: controller.cancelSignalFlow,
            style: OutlinedButton.styleFrom(
              foregroundColor: _text3,
              side: BorderSide(color: _border),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text('Cancel signal'),
          ),
        ),
      ],
    );
  }

  Widget _screenArriving(SoberSignalController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'RESPONDER UPDATE',
          style: GoogleFonts.dmMono(
            color: _text3,
            letterSpacing: 1.2,
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _green.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _green.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _green.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _green.withValues(alpha: 0.3)),
                ),
                child: Center(
                  child: SvgPicture.string(
                    _starSvg,
                    width: 16,
                    height: 16,
                    colorFilter: const ColorFilter.mode(_green, BlendMode.srcIn),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Anonymous member',
                      style: TextStyle(
                        color: _green,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Heading toward you · ~40 ft',
                      style: TextStyle(color: _greenText, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _bg3,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'STAY VISIBLE — use your beacon',
                style: GoogleFonts.dmMono(
                  color: _text3,
                  letterSpacing: 1.0,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: _SignalBeacon(
                  enabled: false,
                  isLoading: false,
                  onTap: null,
                  color: _signal,
                  label: 'ON',
                  showPulse: true,
                  size: 80,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _infoBlock(
          title: 'TIPS',
          lines: const [
            'Wave your phone so the screen is visible',
            'Stay where you are if possible',
            'Call 911 if there\'s immediate danger',
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: controller.resolveSignalFlow,
            style: ElevatedButton.styleFrom(
              backgroundColor: _green.withValues(alpha: 0.12),
              foregroundColor: _green,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text('Crisis resolved — I\'m okay'),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: controller.goBackToBeacon,
            style: OutlinedButton.styleFrom(
              foregroundColor: _text3,
              side: BorderSide(color: _border),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text('Back to beacon'),
          ),
        ),
      ],
    );
  }

  Widget _screenResolved(BuildContext context, SoberSignalController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: _green.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(36),
              border: Border.all(color: _green.withValues(alpha: 0.3)),
            ),
            child: Center(
              child: SvgPicture.string(
                _successSvg,
                width: 30,
                height: 30,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'You\'re okay. Signal closed.',
          style: TextStyle(
            color: _text,
            fontSize: 17,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Logged anonymously to help improve the SOBERSYNQ community.',
          style: TextStyle(color: _text3, fontSize: 12, height: 1.6),
        ),
        const SizedBox(height: 16),
        _summaryCard(controller),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () {
              controller.resetSignalFlow();
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _blue.withValues(alpha: 0.2),
              foregroundColor: _blue,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text('Back to event'),
          ),
        ),
      ],
    );
  }

  Widget _alertPreviewCard(String eventName) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _bg3,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _signal.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ALERT PREVIEW',
            style: GoogleFonts.dmMono(
              color: _text3,
              letterSpacing: 1.0,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Sober Signal — someone needs support',
            style: TextStyle(
              color: _text,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$eventName · approx. 40 ft · anonymous',
            style: const TextStyle(color: _text3, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _whatHappensCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _bg3,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'WHAT HAPPENS',
            style: GoogleFonts.dmMono(
              color: _text3,
              letterSpacing: 1.0,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          _checkRow('Identity stays anonymous'),
          _checkRow('Approximate location only'),
          _checkRow('You can cancel at any time'),
          _checkRow('Logged anonymously on resolve'),
        ],
      ),
    );
  }

  Widget _checkRow(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: _green.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _green.withValues(alpha: 0.3)),
            ),
            child: Center(
              child: SvgPicture.string(
                _checkMiniSvg,
                width: 8,
                height: 8,
                colorFilter: const ColorFilter.mode(_green, BlendMode.srcIn),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: _text2, fontSize: 12, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoBlock({
    required String title,
    required List<String> lines,
    bool numbered = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _bg3,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.dmMono(
              color: _text3,
              fontSize: 10,
              letterSpacing: 1.0,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < lines.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (numbered)
                    Text(
                      '${i + 1}',
                      style: const TextStyle(
                        color: _signal,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  else
                    const Text('·', style: TextStyle(color: _text3)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      lines[i],
                      style: const TextStyle(color: _text2, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _summaryCard(SoberSignalController controller) {
    final responding = controller.responderCount.value;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _bg3,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SESSION SUMMARY',
            style: GoogleFonts.dmMono(
              color: _text3,
              letterSpacing: 1.0,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          _summaryRow('Notified', controller.notifiedCount.value.toString()),
          _summaryRow('Responded', responding.toString()),
          _summaryRow('Response time', '~28 sec'),
          _summaryRow('Identity', 'Anonymous', accent: _green),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value, {Color? accent}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: _text3, fontSize: 12),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: accent ?? _text,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statMini(String value, String label, {Color? accent}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: _bg3,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: accent ?? _text,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.dmMono(
              color: _text3,
              fontSize: 9,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill(
    String label, {
    required _PillStyle style,
    Widget? leading,
  }) {
    Color borderColor;
    Color textColor;
    Color bgColor;

    switch (style) {
      case _PillStyle.checked:
        borderColor = _green.withValues(alpha: 0.3);
        textColor = _green;
        bgColor = _green.withValues(alpha: 0.12);
        break;
      case _PillStyle.signal:
        borderColor = _signal.withValues(alpha: 0.35);
        textColor = _signal;
        bgColor = _signal.withValues(alpha: 0.12);
        break;
      case _PillStyle.neutral:
        borderColor = _border;
        textColor = _text2;
        bgColor = _bg3;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) leading,
          if (leading != null) const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _nearbyMembersCard(String eventId) {
    if (eventId.isEmpty) {
      return _simpleCard('NEARBY SOBER MEMBERS', '0',
          'within 300 ft of your location');
    }

    final stream = FirebaseFirestore.instance
        .collection('sober_events')
        .doc(eventId)
        .collection('checkins')
        .snapshots();

    return StreamBuilder<QuerySnapshot>(
      stream: stream,
      builder: (context, snap) {
        final count = snap.data?.docs.length ?? 0;
        final display = count > 0 ? (count - 1).clamp(0, 999).toString() : '0';
        return _simpleCard(
          'NEARBY SOBER MEMBERS',
          display,
          'within 300 ft of your location',
        );
      },
    );
  }

  Widget _checkOutRow(SoberSignalController controller) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _bg3,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _green.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.verified_user, color: _green),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Checked in',
              style: const TextStyle(
                color: _green,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: controller.globalCheckOut,
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            child: const Text('Check out'),
          ),
        ],
      ),
    );
  }

  Widget _nearbyEventsSection(SoberSignalController controller) {
    if (controller.nearbyEvents.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Nearby events',
            style: TextStyle(
              color: _text,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'No recognized events nearby right now.',
            style: const TextStyle(
              color: _text3,
              fontSize: 13,
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Nearby events',
          style: TextStyle(
            color: _text,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        ...controller.nearbyEvents.map(
          (event) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _bg3,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.name,
                        style: const TextStyle(
                          color: _text,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        event.description,
                        style: const TextStyle(
                          fontSize: 13,
                          color: _text3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: controller.isCheckingIn.value
                      ? null
                      : () => controller.checkInToEvent(event),
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        controller.currentEvent.value?.id == event.id
                        ? _green
                        : _signal,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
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
      ],
    );
  }

  Widget _plannerEventsSection(
    BuildContext context,
    SoberSignalController controller,
  ) {
    final svc = EventService();
    final auth = Get.isRegistered<FirebaseAuthService>()
        ? Get.find<FirebaseAuthService>()
        : null;
    final userId = auth?.currentUser?.uid ?? '';
    final userName = auth?.currentUser?.displayName ?? 'Guest';

    return StreamBuilder<List<EventModel>>(
      stream: svc.getEvents(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Text(
            'Could not load events.',
            style: const TextStyle(color: _text3),
          );
        }
        final rawEvents = snap.data ?? const <EventModel>[];
        final events = rawEvents.where((e) {
          final title = e.title.trim().toLowerCase();
          final location = e.location.trim().toLowerCase();
          if (title.isEmpty) return false;
          if (title.startsWith('untitled')) return false;
          if (title.contains('test event')) return false;
          if (title.contains('sample')) return false;
          if (title.contains('event 2')) return false;
          if (location == 'location tbd') return false;
          return true;
        }).toList();
        if (events.isEmpty) {
          return Text(
            'No events yet.',
            style: const TextStyle(color: _text3),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Event list',
              style: TextStyle(
                color: _text,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            ...events.map(
              (e) => Obx(() {
                final checkedId = controller.lastCheckedInEventId.value;
                final isChecked = checkedId == e.id;
                return EventCard(
                  event: e,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EventDetailScreen(
                        event: e,
                        userId: userId,
                        userName: userName,
                      ),
                    ),
                  ),
                  onCheckIn: isChecked
                      ? null
                      : () => controller.checkInToPlannerEvent(e),
                  checkInLabel: isChecked ? 'Checked In' : 'Check In',
                  checkInActive: isChecked,
                );
              }),
            ),
          ],
        );
      },
    );
  }

  Widget _simpleCard(String title, String value, String subtitle) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _bg3,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.dmMono(
              color: _text3,
              letterSpacing: 1.0,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: _text,
              fontSize: 26,
              fontWeight: FontWeight.w500,
              height: 1.0,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: _text3,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sosButton({
    required SoberSignalController controller,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return _SignalBeacon(
      enabled: enabled,
      isLoading: controller.isSendingSOS.value,
      onTap: enabled ? onTap : null,
      color: _signal,
      label: 'SOBER SIGNAL',
    );
  }

  Widget _broadcastingStats(SoberSignalController controller) {
    final responding = controller.responderCount.value;
    final notified = controller.notifiedCount.value;
    final elapsed = controller.signalElapsedSeconds.value;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _statMini(
                responding.toString(),
                'RESPONDING',
                accent: responding > 0 ? _signal : _text,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(child: _statMini(notified.toString(), 'NOTIFIED')),
            const SizedBox(width: 8),
            Expanded(child: _statMini('${elapsed}s', 'ELAPSED')),
          ],
        ),
        const SizedBox(height: 12),
        if (responding == 0)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _bg3,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _border),
            ),
            child: Column(
              children: const [
                Text(
                  'Searching for responders',
                  style: TextStyle(color: _text3, fontSize: 12),
                ),
                SizedBox(height: 6),
                _TypingDots(color: _text3, size: 5),
              ],
            ),
          )
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _green.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _green.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Support is on the way',
                  style: TextStyle(
                    color: _green,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  '1 member is heading toward you now',
                  style: TextStyle(color: _greenText, fontSize: 11),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _broadcastingCard(SoberSignalController controller) {
    final responding = controller.responderCount.value;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _bg3,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SIGNAL BROADCASTING',
            style: const TextStyle(
              color: _signal,
              letterSpacing: 1.4,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            responding > 0
                ? 'Support is on the way'
                : 'Searching for responders',
            style: const TextStyle(
              color: _text,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            responding > 0
                ? '$responding member(s) responding'
                : 'We\'ll notify nearby sober members.',
            style: const TextStyle(color: _text3, fontSize: 12),
          ),
        ],
      ),
    );
  }

  String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  void _showSosDialog({required SoberSignalController controller}) {
    final textCtrl = TextEditingController();

    Get.dialog(
      AlertDialog(
        backgroundColor: _bg2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Activate Sober Signal?',
          style: TextStyle(color: _text, fontWeight: FontWeight.w600),
        ),
        content: TextField(
          controller: textCtrl,
          maxLines: 3,
          style: const TextStyle(color: _text),
          decoration: const InputDecoration(
            hintText: 'Optional: describe what you need help with',
            hintStyle: TextStyle(color: _text3),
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
            child: const Text('Activate'),
          ),
        ],
      ),
    );
  }

  void _showSosAlertsBottomSheet(
    BuildContext context,
    SosNotificationController controller,
    SoberSignalController signalController,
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
                        Get.back();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => SosHelpPage(
                              eventId: alert.eventId,
                              signalId: alert.signalId,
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

class _SignalBeacon extends StatefulWidget {
  final bool enabled;
  final bool isLoading;
  final VoidCallback? onTap;
  final Color color;
  final String label;
  final double size;
  final bool showPulse;

  const _SignalBeacon({
    required this.enabled,
    required this.isLoading,
    required this.onTap,
    required this.color,
    required this.label,
    this.size = 110,
    this.showPulse = true,
  });

  @override
  State<_SignalBeacon> createState() => _SignalBeaconState();
}

class _SignalBeaconState extends State<_SignalBeacon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseSize = widget.size;
    final ringSize = widget.size + 40;
    final pulseColor = widget.color.withValues(alpha: 0.18);
    final faintColor = widget.color.withValues(alpha: 0.07);

    return GestureDetector(
      onTap: widget.enabled ? widget.onTap : null,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: ringSize,
        height: ringSize,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final t = _controller.value;
            final t2 = (t + 0.55) % 1.0;
            final breathe = 1 + 0.04 * (0.5 - (0.5 - t).abs()) * 2;
            return Stack(
              alignment: Alignment.center,
              children: [
                if (widget.showPulse) _ring(t, ringSize, pulseColor),
                if (widget.showPulse) _ring(t2, ringSize, faintColor),
                Transform.scale(
                  scale: widget.enabled ? breathe : 1.0,
                  child: Container(
                    width: baseSize,
                    height: baseSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.enabled ? widget.color : const Color(0xFF3B3A38),
                    ),
                    child: Center(
                      child: widget.isLoading
                          ? const SizedBox(
                              width: 28,
                              height: 28,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SvgPicture.string(
                                  SoberSignalPage._starSvg,
                                  width: widget.size > 90 ? 26 : 18,
                                  height: widget.size > 90 ? 26 : 18,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  widget.label,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.dmMono(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w500,
                                    fontSize: widget.size > 90 ? 10 : 9,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _ring(double t, double size, Color color) {
    final scale = 0.85 + (1.55 - 0.85) * t;
    final opacity = (1 - t).clamp(0.0, 1.0);
    return Opacity(
      opacity: opacity * 0.7,
      child: Transform.scale(
        scale: scale,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
          ),
        ),
      ),
    );
  }
}

class _TypingDots extends StatefulWidget {
  final Color color;
  final double size;

  const _TypingDots({required this.color, required this.size});

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final phase = (_controller.value + i * 0.2) % 1.0;
            final opacity = phase < 0.4 ? 0.3 + phase * 1.75 : 0.3;
            return Opacity(
              opacity: opacity,
              child: Container(
                width: widget.size,
                height: widget.size,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color,
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

enum _PillStyle { checked, signal, neutral }











