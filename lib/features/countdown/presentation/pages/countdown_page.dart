import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart';
import '../../../../core/widgets/custom_background.dart';
import '../controllers/countdown_controller.dart';

class CountdownPage extends StatelessWidget {
  const CountdownPage({super.key});

  @override
  Widget build(BuildContext context) {
    // ✅ FIX: Don't create a new controller every rebuild.
    final CountdownController controller =
        Get.isRegistered<CountdownController>()
        ? Get.find<CountdownController>()
        : Get.put(CountdownController(), permanent: true);

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(context), // ✅ Pass context for proper navigation
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: UiScale.s(20)),
                  child: Column(
                    children: [
                      SizedBox(height: UiScale.s(20)),

                      // Shield Status Card
                      _buildShieldStatusCard(context, controller),

                      SizedBox(height: UiScale.s(18)),

                      // Time Display Card
                      _buildTimeDisplayCard(controller),

                      SizedBox(height: UiScale.s(18)),

                      // Whole Journey Anchor Card
                      _buildWholeJourneyAnchorCard(context, controller),

                      SizedBox(height: UiScale.s(18)),

                      // Affirmation Card
                      _buildAffirmationCard(controller),

                      SizedBox(height: UiScale.s(18)),

                      // Reset Card
                      _buildResetCard(controller),

                      SizedBox(height: UiScale.s(20)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────────────────────── HEADER ─────────────────────────────

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: UiScale.s(20),
        vertical: UiScale.s(16),
      ),
      child: Row(
        children: [
          // ✅ FIXED: Back Button with proper navigation handling
          GestureDetector(
            onTap: () {
              // Close any open overlays first
              Get.closeAllSnackbars();

              // Check if there's a page to go back to
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
                // Fallback: use Get.back with overlay closing
                Get.back(closeOverlays: true);
              }
            },
            child: Container(
              width: UiScale.s(40),
              height: UiScale.s(40),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(UiScale.s(12)),
                border: Border.all(
                  color: Colors.white.withOpacity(0.2),
                  width: 1,
                ),
              ),
              child: Center(
                child: Icon(
                  Icons.arrow_back_ios_new,
                  color: Colors.white,
                  size: UiScale.s(18),
                ),
              ),
            ),
          ),
          const Spacer(),
          Column(
            children: [
              Text(
                'Sobriety Clock',
                style: TextStyle(
                  fontSize: UiScale.s(20),
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: UiScale.s(2)),
              Text(
                'Your Sacred Journey',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.6),
                  fontSize: UiScale.s(12),
                ),
              ),
            ],
          ),
          const Spacer(),
          SizedBox(width: UiScale.s(40)),
        ],
      ),
    );
  }

  // ───────────────────── SHIELD STATUS CARD ─────────────────────

  Widget _buildShieldStatusCard(
    BuildContext context,
    CountdownController controller,
  ) {
    return GestureDetector(
      onTap: () => _showSobrietyDatePicker(context, controller),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(UiScale.s(24)),
        decoration: BoxDecoration(
          color: const Color(0xFF1A2332).withOpacity(0.8),
          borderRadius: BorderRadius.circular(UiScale.s(24)),
          border: Border.all(
            color: const Color(0xFF3D5A80).withOpacity(0.5),
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            SizedBox(
              height: UiScale.s(200),
              width: UiScale.s(200),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: Size(UiScale.s(200), UiScale.s(200)),
                    painter: _AnimatedCirclePainter(),
                  ),

                  // Animated Flipping Coin
                  const _FlippingCoin(),

                  // Status Text Overlay
                  Positioned(
                    bottom: 0,
                    child: Obx(() {
                      return Column(
                        children: [
                          Text(
                            controller.shieldStatus.value,
                            style: TextStyle(
                              fontSize: UiScale.s(20),
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: UiScale.s(6)),
                          Text(
                            '',
                            style: TextStyle(
                              fontSize: UiScale.s(13),
                              color: Colors.white.withOpacity(0.6),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      );
                    }),
                  ),
                ],
              ),
            ),
            SizedBox(height: UiScale.s(16)),
            Text(
              'Tap to edit or enter your sobriety date',
              style: TextStyle(
                fontSize: UiScale.s(12),
                color: Colors.white.withOpacity(0.5),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // ───────────────────── TIME DISPLAY CARD ─────────────────────

  Widget _buildTimeDisplayCard(CountdownController controller) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(UiScale.s(24)),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2332).withOpacity(0.8),
        borderRadius: BorderRadius.circular(UiScale.s(24)),
        border: Border.all(
          color: const Color(0xFF3D5A80).withOpacity(0.5),
          width: 1.5,
        ),
      ),
      child: Obx(() {
        final totalDays = controller.totalDays.value;

        return Column(
          children: [
            Text(
              'Time Since Last Relapse',
              style: TextStyle(
                fontSize: UiScale.s(20),
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            SizedBox(height: UiScale.s(4)),
            Text(
              'Every moment is a victory',
              style: TextStyle(
                fontSize: UiScale.s(13),
                color: Colors.white.withOpacity(0.6),
              ),
            ),
            SizedBox(height: UiScale.s(24)),

            // ✅ Display: Years, Months, Days only
            LayoutBuilder(
              builder: (context, constraints) {
                final years = (totalDays / 365).floor();
                final remainingDaysAfterYears = totalDays - (years * 365);
                final months = (remainingDaysAfterYears / 30).floor();
                final days = remainingDaysAfterYears % 30;

                return Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: UiScale.s(5)),
                        child: _buildTimeBox(
                          value: years.toString(),
                          label: 'YEARS',
                          highlighted: true,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: UiScale.s(5)),
                        child: _buildTimeBox(
                          value: months.toString(),
                          label: 'MONTHS',
                          highlighted: false,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: UiScale.s(5)),
                        child: _buildTimeBox(
                          value: days.toString(),
                          label: 'DAYS',
                          highlighted: false,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),

            SizedBox(height: UiScale.s(24)),

            if (controller.milestoneMessage.value.isNotEmpty)
              Container(
                padding: EdgeInsets.all(UiScale.s(16)),
                decoration: BoxDecoration(
                  color: const Color(0xFF8B5CF6).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(UiScale.s(16)),
                  border: Border.all(
                    color: const Color(0xFF8B5CF6).withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Text('🏆', style: TextStyle(fontSize: UiScale.s(24))),
                    SizedBox(width: UiScale.s(12)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            controller.milestoneMessage.value,
                            style: TextStyle(
                              fontSize: UiScale.s(16),
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          if (controller.milestoneDescription.value.isNotEmpty)
                            Padding(
                              padding: EdgeInsets.only(top: UiScale.s(4)),
                              child: Text(
                                controller.milestoneDescription.value,
                                style: TextStyle(
                                  fontSize: UiScale.s(12),
                                  color: Colors.white.withOpacity(0.7),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      }),
    );
  }

  // ───────────────────── WHOLE JOURNEY ANCHOR CARD ─────────────────────

  Widget _buildWholeJourneyAnchorCard(
    BuildContext context,
    CountdownController controller,
  ) {
    return GestureDetector(
      onTap: () => _showWholeJourneyAnchorPicker(context, controller),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(UiScale.s(20)),
        decoration: BoxDecoration(
          color: const Color(0xFF1A2332).withOpacity(0.8),
          borderRadius: BorderRadius.circular(UiScale.s(24)),
          border: Border.all(
            color: const Color(0xFF3D5A80).withOpacity(0.5),
            width: 1.5,
          ),
        ),
        child: Obx(() {
          final anchor = controller.originalSobrietyDate;
          final has = controller.hasSobrietyDate.value;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.auto_awesome_rounded,
                    color: const Color(0xFFEFD669),
                    size: UiScale.s(20),
                  ),
                  SizedBox(width: UiScale.s(8)),
                  Expanded(
                    child: Text(
                      'Your Whole Journey Start',
                      style: TextStyle(
                        fontSize: UiScale.s(16),
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.edit_calendar,
                    color: Colors.white.withOpacity(0.7),
                    size: UiScale.s(18),
                  ),
                ],
              ),
              SizedBox(height: UiScale.s(10)),
              Text(
                anchor != null ? _formatDate(anchor) : (has ? 'Not set' : 'Set sobriety date first'),
                style: TextStyle(
                  fontSize: UiScale.s(14),
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withOpacity(anchor != null ? 0.95 : 0.7),
                ),
              ),
              SizedBox(height: UiScale.s(6)),
              Text(
                'Tap to edit the anchor used for “Your Whole Journey”.',
                style: TextStyle(
                  fontSize: UiScale.s(12),
                  color: Colors.white.withOpacity(0.6),
                  height: 1.3,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildTimeBox({
    required String value,
    required String label,
    required bool highlighted,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: Container(
            decoration: BoxDecoration(
              color: highlighted
                  ? const Color(0xFF8B5CF6).withOpacity(0.2)
                  : const Color(0xFF0F1419),
              borderRadius: BorderRadius.circular(UiScale.s(16)),
              border: Border.all(
                color: highlighted
                    ? const Color(0xFF8B5CF6)
                    : Colors.white.withOpacity(0.1),
                width: highlighted ? 2 : 1,
              ),
            ),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: UiScale.s(6)),
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: UiScale.s(28),
                      fontWeight: FontWeight.bold,
                      color: highlighted
                          ? const Color(0xFF8B5CF6)
                          : Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: UiScale.s(8)),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: TextStyle(
              fontSize: UiScale.s(10),
              fontWeight: FontWeight.w600,
              color: Colors.white.withOpacity(0.6),
              letterSpacing: 0.5,
            ),
          ),
        ),
      ],
    );
  }

  // ───────────────────── AFFIRMATION CARD ─────────────────────

  Widget _buildAffirmationCard(CountdownController controller) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(UiScale.s(24)),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2332).withOpacity(0.8),
        borderRadius: BorderRadius.circular(UiScale.s(24)),
        border: Border.all(
          color: const Color(0xFF3D5A80).withOpacity(0.5),
          width: 1.5,
        ),
      ),
      child: Obx(() {
        return Column(
          children: [
            Text('🎀', style: TextStyle(fontSize: UiScale.s(32))),
            SizedBox(height: UiScale.s(12)),
            Text(
              "Today's Affirmation",
              style: TextStyle(
                fontSize: UiScale.s(20),
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            SizedBox(height: UiScale.s(16)),
            Text(
              controller.todayAffirmation.value,
              style: TextStyle(
                fontSize: UiScale.s(15),
                color: Colors.white.withOpacity(0.9),
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: UiScale.s(12)),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.favorite,
                  size: UiScale.s(14),
                  color: Colors.white.withOpacity(0.5),
                ),
                SizedBox(width: UiScale.s(6)),
                Text(
                  controller.affirmationSubtitle.value,
                  style: TextStyle(
                    fontSize: UiScale.s(12),
                    color: Colors.white.withOpacity(0.5),
                  ),
                ),
              ],
            ),
          ],
        );
      }),
    );
  }

  // ───────────────────── RESET CARD ─────────────────────

  Widget _buildResetCard(CountdownController controller) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(UiScale.s(24)),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2332).withOpacity(0.8),
        borderRadius: BorderRadius.circular(UiScale.s(24)),
        border: Border.all(
          color: const Color(0xFF3D5A80).withOpacity(0.5),
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          Text(
            'Need to Reset?',
            style: TextStyle(
              fontSize: UiScale.s(20),
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          SizedBox(height: UiScale.s(8)),
          Text(
            "Recovery is a journey, not perfection. There's no shame in starting again.",
            style: TextStyle(
              fontSize: UiScale.s(13),
              color: Colors.white.withOpacity(0.7),
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: UiScale.s(20)),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: controller.resetCountdown,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E293B),
                padding: EdgeInsets.symmetric(
                  horizontal: UiScale.s(18),
                  vertical: UiScale.s(16),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(UiScale.s(16)),
                  side: BorderSide(
                    color: Colors.white.withOpacity(0.2),
                    width: 1,
                  ),
                ),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.refresh,
                      color: Colors.white,
                      size: UiScale.s(20),
                    ),
                    SizedBox(width: UiScale.s(10)),
                    Text(
                      'Reset Clock with Compassion',
                      style: TextStyle(
                        fontSize: UiScale.s(14),
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────────── SOBRIETY DATE PICKER ──────────────────────

  void _showSobrietyDatePicker(
    BuildContext context,
    CountdownController countdown,
  ) {
    DateTime selectedDate = countdown.sobrietyStartDate ?? DateTime.now();
    TimeOfDay selectedTime = countdown.sobrietyStartDate != null
        ? TimeOfDay.fromDateTime(countdown.sobrietyStartDate!)
        : TimeOfDay.now();

    Get.bottomSheet(
      Container(
        padding: EdgeInsets.all(UiScale.s(24)),
        decoration: BoxDecoration(
          color: const Color(0xFF1A2332),
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(UiScale.s(24)),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: UiScale.s(40),
              height: UiScale.s(4),
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(UiScale.s(2)),
              ),
            ),
            SizedBox(height: UiScale.s(20)),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.calendar_today,
                  color: AppTheme.accentPurple,
                  size: UiScale.s(24),
                ),
                SizedBox(width: UiScale.s(10)),
                Text(
                  'Set Your Sobriety Date',
                  style: TextStyle(
                    fontSize: UiScale.s(20),
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            SizedBox(height: UiScale.s(8)),
            Text(
              'When did your journey begin?',
              style: TextStyle(
                color: Colors.white.withOpacity(0.6),
                fontSize: UiScale.s(14),
              ),
            ),
            SizedBox(height: UiScale.s(24)),
            StatefulBuilder(
              builder: (context, setState) {
                return Column(
                  children: [
                    _buildPickerTile(
                      icon: Icons.calendar_month,
                      title: _formatDate(selectedDate),
                      subtitle: 'Tap to change date',
                      onTap: () async {
                        final earliestYear = DateTime.now().year - 80;
                        final firstDate = DateTime(earliestYear, 1, 1);
                        final lastDayInMonth =
                            DateTime(earliestYear, selectedDate.month + 1, 0)
                                .day;
                        final safeDay = selectedDate.day
                            .clamp(1, lastDayInMonth)
                            .toInt();

                        final picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime(
                            earliestYear,
                            selectedDate.month,
                            safeDay,
                          ),
                          firstDate: firstDate,
                          lastDate: DateTime.now(),
                          builder: (context, child) {
                            return Theme(
                              data: ThemeData.dark().copyWith(
                                colorScheme: const ColorScheme.dark(
                                  primary: Color(0xFF8B5CF6),
                                  surface: Color(0xFF1A2332),
                                ),
                              ),
                              child: child!,
                            );
                          },
                        );
                        if (picked != null) {
                          setState(() => selectedDate = picked);
                        }
                      },
                    ),
                    SizedBox(height: UiScale.s(12)),
                    _buildPickerTile(
                      icon: Icons.access_time,
                      title: selectedTime.format(context),
                      subtitle: 'Tap to change time (optional)',
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: selectedTime,
                          builder: (context, child) {
                            return Theme(
                              data: ThemeData.dark().copyWith(
                                colorScheme: const ColorScheme.dark(
                                  primary: Color(0xFF8B5CF6),
                                  surface: Color(0xFF1A2332),
                                ),
                              ),
                              child: child!,
                            );
                          },
                        );
                        if (picked != null) {
                          setState(() => selectedTime = picked);
                        }
                      },
                    ),
                    SizedBox(height: UiScale.s(20)),
                    Container(
                      padding: EdgeInsets.all(UiScale.s(16)),
                      decoration: BoxDecoration(
                        color: AppTheme.accentPurple.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(UiScale.s(12)),
                        border: Border.all(
                          color: AppTheme.accentPurple.withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.celebration,
                            color: AppTheme.accentPurple,
                            size: UiScale.s(20),
                          ),
                          SizedBox(width: UiScale.s(10)),
                          Text(
                            '${_formatDate(selectedDate)} at ${selectedTime.format(context)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                              fontSize: UiScale.s(14),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
            SizedBox(height: UiScale.s(24)),
            SizedBox(
              width: double.infinity,
              child: Obx(() {
                return ElevatedButton(
                  onPressed: () async {
                    final sobrietyDateTime = DateTime(
                      selectedDate.year,
                      selectedDate.month,
                      selectedDate.day,
                      selectedTime.hour,
                      selectedTime.minute,
                    );

                    final success = await countdown.setSobrietyDate(
                      sobrietyDateTime,
                    );
                    if (success) {
                      Get.back(closeOverlays: true);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentPurple,
                    padding: EdgeInsets.symmetric(vertical: UiScale.s(16)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(UiScale.s(12)),
                    ),
                  ),
                  child: Text(
                    countdown.hasSobrietyDate.value
                        ? 'Update Sobriety Date'
                        : 'Begin Tracking My Journey',
                    style: TextStyle(
                      fontSize: UiScale.s(16),
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                );
              }),
            ),
            SizedBox(height: UiScale.s(16)),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }

  // ───────────────────── WHOLE JOURNEY ANCHOR PICKER ──────────────────────

  void _showWholeJourneyAnchorPicker(
    BuildContext context,
    CountdownController countdown,
  ) {
    if (!countdown.hasSobrietyDate.value) {
      Get.snackbar(
        'Set sobriety date first',
        'Please set your sobriety start date before editing your whole-journey anchor.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF8B5CF6),
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
      );
      return;
    }

    DateTime selectedDate = countdown.originalSobrietyDate ??
        countdown.sobrietyStartDate ??
        DateTime.now();
    TimeOfDay selectedTime = (countdown.originalSobrietyDate != null)
        ? TimeOfDay.fromDateTime(countdown.originalSobrietyDate!)
        : TimeOfDay.fromDateTime(countdown.sobrietyStartDate ?? DateTime.now());

    Get.bottomSheet(
      Container(
        padding: EdgeInsets.all(UiScale.s(24)),
        decoration: BoxDecoration(
          color: const Color(0xFF1A2332),
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(UiScale.s(24)),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: UiScale.s(40),
              height: UiScale.s(4),
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(UiScale.s(2)),
              ),
            ),
            SizedBox(height: UiScale.s(20)),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  color: const Color(0xFFEFD669),
                  size: UiScale.s(24),
                ),
                SizedBox(width: UiScale.s(10)),
                Text(
                  'Whole Journey Start',
                  style: TextStyle(
                    fontSize: UiScale.s(20),
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            SizedBox(height: UiScale.s(8)),
            Text(
              'This anchor powers “Your Whole Journey” totals.',
              style: TextStyle(
                color: Colors.white.withOpacity(0.6),
                fontSize: UiScale.s(14),
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: UiScale.s(24)),
            StatefulBuilder(
              builder: (context, setState) {
                return Column(
                  children: [
                    _buildPickerTile(
                      icon: Icons.calendar_month,
                      title: _formatDate(selectedDate),
                      subtitle: 'Tap to change date',
                      onTap: () async {
                        final earliestYear = DateTime.now().year - 80;
                        final firstDate = DateTime(earliestYear, 1, 1);
                        final lastDayInMonth =
                            DateTime(earliestYear, selectedDate.month + 1, 0)
                                .day;
                        final safeDay = selectedDate.day
                            .clamp(1, lastDayInMonth)
                            .toInt();

                        final picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime(
                            earliestYear,
                            selectedDate.month,
                            safeDay,
                          ),
                          firstDate: firstDate,
                          lastDate: countdown.sobrietyStartDate ?? DateTime.now(),
                          builder: (context, child) {
                            return Theme(
                              data: ThemeData.dark().copyWith(
                                colorScheme: const ColorScheme.dark(
                                  primary: Color(0xFF8B5CF6),
                                  surface: Color(0xFF1A2332),
                                ),
                              ),
                              child: child!,
                            );
                          },
                        );
                        if (picked != null) {
                          setState(() => selectedDate = picked);
                        }
                      },
                    ),
                    SizedBox(height: UiScale.s(12)),
                    _buildPickerTile(
                      icon: Icons.access_time,
                      title: selectedTime.format(context),
                      subtitle: 'Tap to change time (optional)',
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: selectedTime,
                          builder: (context, child) {
                            return Theme(
                              data: ThemeData.dark().copyWith(
                                colorScheme: const ColorScheme.dark(
                                  primary: Color(0xFF8B5CF6),
                                  surface: Color(0xFF1A2332),
                                ),
                              ),
                              child: child!,
                            );
                          },
                        );
                        if (picked != null) {
                          setState(() => selectedTime = picked);
                        }
                      },
                    ),
                    SizedBox(height: UiScale.s(20)),
                    Container(
                      padding: EdgeInsets.all(UiScale.s(16)),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFD669).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(UiScale.s(12)),
                        border: Border.all(
                          color: const Color(0xFFEFD669).withOpacity(0.25),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.lock_clock,
                            color: const Color(0xFFEFD669),
                            size: UiScale.s(20),
                          ),
                          SizedBox(width: UiScale.s(10)),
                          Flexible(
                            child: Text(
                              '${_formatDate(selectedDate)} at ${selectedTime.format(context)}',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                                fontSize: UiScale.s(14),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
            SizedBox(height: UiScale.s(24)),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  final anchorDateTime = DateTime(
                    selectedDate.year,
                    selectedDate.month,
                    selectedDate.day,
                    selectedTime.hour,
                    selectedTime.minute,
                  );
                  final success = await countdown.setOriginalSobrietyDate(
                    anchorDateTime,
                  );
                  if (success) {
                    Get.back(closeOverlays: true);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFEFD669),
                  padding: EdgeInsets.symmetric(vertical: UiScale.s(16)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(UiScale.s(12)),
                  ),
                ),
                child: Text(
                  'Update Whole Journey Start',
                  style: TextStyle(
                    fontSize: UiScale.s(16),
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0B1220),
                  ),
                ),
              ),
            ),
            SizedBox(height: UiScale.s(16)),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }

  Widget _buildPickerTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(UiScale.s(12)),
      child: Container(
        padding: EdgeInsets.all(UiScale.s(16)),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(UiScale.s(12)),
          border: Border.all(color: AppTheme.accentPurple.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.accentPurple, size: UiScale.s(20)),
            SizedBox(width: UiScale.s(16)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: UiScale.s(16),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: UiScale.s(2)),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.5),
                      fontSize: UiScale.s(12),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: Colors.white.withOpacity(0.3),
              size: UiScale.s(16),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}

// ───────────────────── FLIPPING COIN WIDGET ─────────────────────

class _FlippingCoin extends StatefulWidget {
  const _FlippingCoin();

  @override
  State<_FlippingCoin> createState() => _FlippingCoinState();
}

class _FlippingCoinState extends State<_FlippingCoin>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  bool _isShowingFront = true;
  bool _isFlipping = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _animation = Tween<double>(
      begin: 0,
      end: math.pi,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() {
          _isShowingFront = !_isShowingFront;
          _isFlipping = false;
        });
      }
    });

    _startFlipCycle();
  }

  void _startFlipCycle() async {
    await Future.delayed(const Duration(seconds: 3));
    while (mounted) {
      setState(() => _isFlipping = true);
      _controller.reset();
      await _controller.forward();
      await Future.delayed(const Duration(seconds: 3));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final CountdownController c = Get.isRegistered<CountdownController>()
        ? Get.find<CountdownController>()
        : Get.put(CountdownController(), permanent: true);

    return Obx(() {
      final totalDays = c.totalDays.value;

      String coinPrefix;
      int coinNumber;

      if (totalDays >= 365) {
        coinPrefix = 'Year';
        coinNumber = (totalDays / 365).floor();
      } else if (totalDays >= 30) {
        coinPrefix = 'Month';
        coinNumber = ((totalDays / 30).floor()).clamp(1, 18);
      } else {
        coinPrefix = 'Day';
        coinNumber = totalDays;
      }

      return AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          final angle = _isFlipping ? _animation.value : 0.0;

          String imagePath;
          if (_isFlipping) {
            if (angle < math.pi / 2) {
              imagePath = _isShowingFront
                  ? 'assets/images/${coinPrefix}_${coinNumber}_Front.webp'
                  : 'assets/images/${coinPrefix}_${coinNumber}_Back.webp';
            } else {
              imagePath = _isShowingFront
                  ? 'assets/images/${coinPrefix}_${coinNumber}_Back.webp'
                  : 'assets/images/${coinPrefix}_${coinNumber}_Front.webp';
            }
          } else {
            imagePath = _isShowingFront
                ? 'assets/images/${coinPrefix}_${coinNumber}_Front.webp'
                : 'assets/images/${coinPrefix}_${coinNumber}_Back.webp';
          }

          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(angle),
            child: Container(
              width: UiScale.s(140),
              height: UiScale.s(140),
              decoration: const BoxDecoration(shape: BoxShape.circle),
              child: ClipOval(
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..rotateY(angle >= math.pi / 2 ? math.pi : 0),
                  child: Image.asset(
                    imagePath,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: const Color(0xFF2D1B4E),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.error_outline,
                                size: UiScale.s(32),
                                color: Colors.red,
                              ),
                              SizedBox(height: UiScale.s(8)),
                              Text(
                                coinPrefix == 'Year'
                                    ? 'Year $coinNumber'
                                    : coinPrefix == 'Month'
                                    ? 'Month $coinNumber'
                                    : 'Day $coinNumber',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: UiScale.s(16),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          );
        },
      );
    });
  }
}

// ───────────────────── ANIMATED CIRCLE PAINTER ─────────────────────

class _AnimatedCirclePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final basePaint = Paint()
      ..color = const Color(0xFF5B21B6).withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    canvas.drawCircle(center, radius, basePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
