import 'dart:ui';
import 'dart:math' as math;
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:video_player/video_player.dart';
import 'package:sober_synq/core/widgets/custom_background.dart';
import 'package:sober_synq/core/widgets/flowing_border.dart';
import 'package:sober_synq/core/widgets/neon_circle_ring.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/glass_ring.dart';
import '../../../../core/utils/ui_scale.dart';
import '../controllers/emergency_controller.dart';
import '../widgets/breath_petals.dart';

const String _calmingVideoStoragePath = 'emergency/Red Light Video.mp4';

class EmergencyPage extends StatelessWidget {
  const EmergencyPage({super.key});

  static const Color _iconCyan = Color(0xFF75F3FF);
  static const Color _iconBlue = Color(0xFF1BA6FF);
  static const Color _iconTeal = Color(0xFF2EF2D1);
  static const Color _iconPink = Color(0xFFFF6BD6);

  Future<void> _closePage(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final popped = await Navigator.of(context).maybePop();
    if (popped) return;

    final nav = Get.key.currentState;
    if (nav != null && nav.canPop()) {
      nav.pop();
    }
  }

  Widget _gradientSvgIcon({
    required String assetPath,
    required double size,
    required List<Color> colors,
  }) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
      ).createShader(Rect.fromLTWH(0, 0, bounds.width, bounds.height)),
      child: SvgPicture.asset(
        assetPath,
        height: size,
        width: size,
        colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
      ),
    );
  }

  Widget _gradientIcon({
    required IconData icon,
    required double size,
    required List<Color> colors,
    Color glowColor = Colors.transparent,
  }) {
    Widget paintedIcon = ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
      ).createShader(Rect.fromLTWH(0, 0, bounds.width, bounds.height)),
      child: Icon(icon, color: Colors.white, size: size),
    );

    if (glowColor == Colors.transparent) {
      return paintedIcon;
    }

    return Stack(
      alignment: Alignment.center,
      children: [
        Opacity(
          opacity: 0.9,
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (bounds) => LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  glowColor.withOpacity(0.9),
                  glowColor.withOpacity(0.35),
                ],
              ).createShader(Rect.fromLTWH(0, 0, bounds.width, bounds.height)),
              child: Icon(icon, color: Colors.white, size: size),
            ),
          ),
        ),
        paintedIcon,
      ],
    );
  }

  Widget _glowBorderCard({
    required Widget child,
    required List<Color> borderColors,
    required Color glowColor,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
      vertical: 16,
      horizontal: 16,
    ),
    EdgeInsetsGeometry? margin,
    double borderRadius = 16,
    double borderWidth = 1.6,
    Color? backgroundColor,
  }) {
    return Container(
      width: double.infinity,
      margin: margin,
      child: FlowingBorder(
        borderRadius: borderRadius,
        strokeWidth: borderWidth,
        colors: borderColors,
        glowColor: glowColor,
        padding: EdgeInsets.all(borderWidth),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            color: backgroundColor ?? AppTheme.buttonColor.withOpacity(0.1),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(EmergencyController());

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Stack(
        children: [
          CustomBackground(
            child: SafeArea(
              child: Column(
                children: [
                  // Header Section
                  _buildHeader(context, controller),

                  // Main Content
                  Expanded(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: SingleChildScrollView(
                          padding: EdgeInsets.symmetric(
                            horizontal: UiScale.s(20),
                          ),
                          child: Column(
                            children: [
                              SizedBox(height: UiScale.s(20)),

                              // You're Not Alone Card
                              _buildYouAreNotAloneCard(controller),

                              SizedBox(height: UiScale.s(20)),

                              // Immediate Assistance Options
                              _buildAssistanceOptions(controller),

                              // Immediate Support Section
                              _buildImmediateSupportSection(controller),

                              // You Are Protected Section
                              _buildProtectedSection(),

                              SizedBox(height: UiScale.s(20)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Emergency Blinking Overlay
          Obx(
            () => controller.isScreenBlinking.value
                ? _buildEmergencyBlinkingOverlay()
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, EmergencyController controller) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: UiScale.s(20),
        vertical: UiScale.s(16),
      ),
      child: Row(
        children: [
          // Back button - FIXED
          GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () async {
              Get.closeAllSnackbars();
              await _closePage(context);
            },
            child: Container(
              width: UiScale.s(40),
              height: UiScale.s(40),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(UiScale.s(20)),
                border: Border.all(color: const Color(0xFF5443B5), width: 1.2),
              ),
              child: Center(
                child: Icon(
                  Icons.arrow_back,
                  color: AppTheme.textPrimary,
                  size: UiScale.s(20),
                ),
              ),
            ),
          ),

          const Spacer(),

          // Center title
          Column(
            children: [
              Text(
                'Emergency Support',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: UiScale.s(20),
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: UiScale.s(2)),
              Text(
                'Immediate Help Available',
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textPrimary,
                  fontSize: UiScale.s(12),
                ),
              ),
            ],
          ),

          const Spacer(),

          // Contacts button
          GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: controller.openContactSelectionPage,
            child: Container(
              width: UiScale.s(40),
              height: UiScale.s(40),
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(UiScale.s(20)),
                border: Border.all(color: AppTheme.accentPurple, width: 1.2),
              ),
              child: Center(
                child: _gradientSvgIcon(
                  assetPath: "assets/icons/contacts.svg",
                  size: UiScale.s(20),
                  colors: const [_iconCyan, AppTheme.accentPurple],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildYouAreNotAloneCard(EmergencyController controller) {
    return CustomCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      borderRadius: 20,
      backgroundColor: AppTheme.surfaceColor.withOpacity(0.5),
      border: Border.all(color: const Color(0xFF5443B5), width: 1.2),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.3),
          blurRadius: 22,
          offset: const Offset(0, 12),
        ),
      ],
      child: Column(
        children: [
          Text(
            'You\'re Not Alone',
            style: AppTheme.headingMedium.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text(
            'Your signal has been received. Support is on the way. Take a moment to breathe.\nYou\'re safe, and help is available.',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textPrimary,
              fontSize: 14,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          Text(
            'Tap to alert contacts and start guided breathing',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 22),
          _buildEmergencyButton(controller),
        ],
      ),
    );
  }

  Widget _buildEmergencyButton(EmergencyController controller) {
    return GestureDetector(
      onTap: controller.showEmergencyHelp,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Soft outer atmosphere glow (floating effect)
          Container(
            width: 260,
            height: 260,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF8B5CF6).withOpacity(0.25),
                  blurRadius: 110,
                  spreadRadius: 10,
                ),
              ],
            ),
          ),
          // Neon Ring Glow (matches provided BoxShadow spec)
          Container(
            width: 232,
            height: 232,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF8B5CF6).withOpacity(0.35),
                  blurRadius: 50,
                  spreadRadius: 5,
                ),
                BoxShadow(
                  color: const Color(0xFF22D3EE).withOpacity(0.16),
                  blurRadius: 70,
                  spreadRadius: 8,
                ),
              ],
            ),
          ),
          NeonCircleRing(
            // Glow is handled by the BoxShadows below (to match the provided spec).
            size: 232,
            strokeWidth: 2.2,
            glowOpacity: 0,
            haloOpacity: 0,
            // Keep cyan as a small "life edge" segment (~10–15%)
            stops: const [0.0, 0.45, 0.60, 0.72, 0.82, 0.90, 1.0],
            colors: const [
              Color(0xFF8B5CF6), // neon violet
              Color(0xFF6366F1), // indigo transition
              Color(0xFF8B5CF6),
              Color(0xFF6366F1),
              Color(0xFF22D3EE), // cyan highlight edge (small)
              Color(0xFF6366F1),
            ],
          ),
          Container(
            width: 205,
            height: 205,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withOpacity(0.18),
                width: 1.2,
              ),
            ),
          ),
          Container(
            width: 152,
            height: 152,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFA855F7), // bright purple highlight
                  Color(0xFF7C3AED), // primary purple
                  Color(0xFF4C1D95), // deep violet shadow
                ],
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Soft top-left highlight to create that "mixed" galaxy glow look.
                DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      center: Alignment.topLeft,
                      radius: 0.85,
                      colors: [
                        Colors.white.withOpacity(0.18),
                        const Color(0xFFA855F7).withOpacity(0.10),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.35, 1.0],
                    ),
                  ),
                ),
                // Subtle bottom-right cool tint for a smoother purple→indigo mix.
                DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      center: Alignment.bottomRight,
                      radius: 0.95,
                      colors: [
                        const Color(0xFF22D3EE).withOpacity(0.08),
                        const Color(0xFF6366F1).withOpacity(0.10),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.45, 1.0],
                    ),
                  ),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: Colors.white,
                      size: 34,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'I NEED\nHELP',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        height: 1.2,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalmingRow(EmergencyController controller) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1D2B64), Color(0xFF0FADAD)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF5443B5), width: 1.0),
          ),
          child: Row(
            children: [
              const Icon(Icons.self_improvement, color: Colors.white, size: 26),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Calming response active',
                      style: AppTheme.bodyMedium.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Breathe in for 4, hold for 7, breathe out for 8. Screen, haptics, and sound are guiding you.',
                      style: AppTheme.caption.copyWith(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Obx(
                () => controller.liveLocationLink.value.isNotEmpty
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white12,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Live link on',
                          style: AppTheme.caption.copyWith(
                            color: Colors.white,
                            fontSize: 11,
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOverridePrompt(EmergencyController controller) {
    return CustomCard(
      backgroundColor: AppTheme.surfaceColor.withOpacity(0.9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.upgrade, color: Colors.redAccent),
              const SizedBox(width: 8),
              Text(
                'Distress Signal Override 2.0',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Escalate to your full support network with live GPS and reminders to call 911/crisis hotlines.',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: controller.triggerOverride,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text(
                'Escalate Now',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMilestoneStats(EmergencyController controller) {
    return const SizedBox.shrink();
  }

  Widget _buildStatPill({required String label, required String value}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor.withOpacity(0.8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: AppTheme.headingMedium.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppTheme.caption.copyWith(
              color: AppTheme.textSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssistanceOptions(EmergencyController controller) {
    return Column(
      children: [
        // First row
        Row(
          children: [
            // Emergency Message to Contacts
            Expanded(
              child: GestureDetector(
                onTap: controller.sendEmergencyMessageToContacts,
                child: CustomCard(
                  height: UiScale.s(140),
                  padding: EdgeInsets.symmetric(
                    horizontal: UiScale.s(14),
                    vertical: UiScale.s(12),
                  ),
                  border: Border.all(
                    color: const Color(0xFF5443B5),
                    width: 1.2,
                  ),
                  borderRadius: 18,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Icon
                      Obx(
                        () => GlassRing(
                          size: 40,
                          stroke: 0.8,
                          child: Center(
                            child: controller.isSendingMessage.value
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppTheme.accentPurple,
                                    ),
                                  )
                                : _gradientSvgIcon(
                                    assetPath: "assets/icons/emergencymess.svg",
                                    size: 24,
                                    colors: const [
                                      AppTheme.accentPurple,
                                      _iconBlue,
                                    ],
                                  ),
                          ),
                        ),
                      ),

                      SizedBox(height: UiScale.s(6)),

                      // Title
                      Text(
                        'Emergency Message',
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                      ),

                      SizedBox(height: UiScale.s(3)),

                      // Subtitle
                      Obx(
                        () => Text(
                          'Send to ${controller.selectedContacts.length} contacts',
                          style: AppTheme.caption.copyWith(
                            color: AppTheme.textPrimary,
                            fontSize: 12,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(width: 12),

            // Share Location
            Expanded(
              child: GestureDetector(
                onTap: controller.shareLocation,
                child: CustomCard(
                  height: UiScale.s(140),
                  padding: EdgeInsets.symmetric(
                    horizontal: UiScale.s(14),
                    vertical: UiScale.s(12),
                  ),
                  border: Border.all(
                    color: const Color(0xFF5443B5),
                    width: 1.2,
                  ),
                  borderRadius: 18,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Icon
                      Obx(
                        () => GlassRing(
                          size: 40,
                          stroke: 0.8,
                          child: Center(
                            child: controller.isSharingLocation.value
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppTheme.accentPurple,
                                    ),
                                  )
                                : _gradientSvgIcon(
                                    assetPath: "assets/icons/location1.svg",
                                    size: 24,
                                    colors: const [_iconTeal, _iconCyan],
                                  ),
                          ),
                        ),
                      ),

                      SizedBox(height: UiScale.s(6)),

                      // Title
                      Text(
                        'Share Location',
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                      ),

                      SizedBox(height: UiScale.s(3)),

                      // Subtitle
                      Text(
                        'Send location via SMS',
                        style: AppTheme.caption.copyWith(
                          color: AppTheme.textPrimary,
                          fontSize: 12,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),

        // Second row - Manage Contacts
        GestureDetector(
          onTap: controller.openContactSelectionPage,
          child: CustomCard(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            border: Border.all(color: const Color(0xFF5443B5), width: 1.2),
            borderRadius: 18,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: _gradientSvgIcon(
                      assetPath: "assets/icons/contacts.svg",
                      size: 28,
                      colors: const [_iconCyan, AppTheme.accentPurple],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Manage Emergency Contacts',
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Obx(
                        () => Text(
                          '${controller.selectedContacts.length}/5 contacts selected',
                          style: AppTheme.caption.copyWith(
                            color: AppTheme.textPrimary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios,
                  color: AppTheme.textPrimary,
                  size: 16,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildImmediateSupportSection(EmergencyController controller) {
    return CustomCard(
      border: Border.all(color: const Color(0xFF5443B5), width: 1.2),
      borderRadius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              GlassRing(
                size: 40,
                stroke: 0.8,
                child: Center(
                  child: _gradientIcon(
                    icon: Icons.favorite,
                    size: 25,
                    colors: const [_iconPink, _iconCyan, AppTheme.accentPurple],
                    glowColor: _iconCyan,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Immediate Support',
                      style: AppTheme.headingMedium.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Multiple ways to get help now',
                      style: AppTheme.bodyMedium.copyWith(
                        color: AppTheme.textPrimary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Support Options
          Column(
            children: [
              // Crisis Hotline
              GestureDetector(
                onTap: controller.callCrisisHotline,
                child: _glowBorderCard(
                  margin: const EdgeInsets.only(bottom: 14),
                  borderRadius: 18,
                  glowColor: AppTheme.accentPurple,
                  borderColors: const [
                    Color(0xFFB26CFF),
                    Color(0xFF7C4DFF),
                    Color(0xFF4C1D95),
                  ],
                  backgroundColor: AppTheme.buttonColor.withOpacity(0.1),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _gradientSvgIcon(
                        assetPath: "assets/icons/phone.svg",
                        size: 22,
                        colors: const [AppTheme.accentPurple, _iconBlue],
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Crisis Hotline: 911',
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Call My Sponsor
              GestureDetector(
                onTap: controller.callSponsor,
                child: _glowBorderCard(
                  margin: const EdgeInsets.only(bottom: 14),
                  borderRadius: 18,
                  glowColor: _iconTeal,
                  borderColors: const [
                    Color(0xFF2EF2D1),
                    Color(0xFF75F3FF),
                    Color(0xFF2D1B69),
                  ],
                  backgroundColor: AppTheme.buttonColor.withOpacity(0.1),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Obx(
                        () => Center(
                          child: controller.isCallingSponsor.value
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppTheme.accentPurple,
                                  ),
                                )
                              : _gradientSvgIcon(
                                  assetPath: "assets/icons/sponsor.svg",
                                  size: 22,
                                  colors: const [_iconTeal, _iconCyan],
                                ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Obx(
                        () => Text(
                          controller.selectedContacts.isNotEmpty
                              ? 'Call ${controller.selectedContacts.first.name}'
                              : 'Call My Sponsor',
                          style: AppTheme.bodyMedium.copyWith(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Higher Self Oracle Chat
              GestureDetector(
                onTap: controller.openOracleChat,
                child: _glowBorderCard(
                  borderRadius: 18,
                  glowColor: AppTheme.accentPurple,
                  borderColors: const [
                    Color(0xFFB26CFF),
                    Color(0xFF7C4DFF),
                    Color(0xFF4C1D95),
                  ],
                  backgroundColor: AppTheme.buttonColor.withOpacity(0.1),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _gradientSvgIcon(
                        assetPath: "assets/icons/chatcelion.svg",
                        size: 22,
                        colors: const [AppTheme.accentPurple, _iconBlue],
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Chat Celion',
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProtectedSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 56,
            height: 56,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Opacity(
                  opacity: 0.9,
                  child: ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: _gradientSvgIcon(
                      assetPath: "assets/icons/protected.svg",
                      size: 50,
                      colors: const [_iconTeal, _iconCyan],
                    ),
                  ),
                ),
                _gradientSvgIcon(
                  assetPath: "assets/icons/protected.svg",
                  size: 46,
                  colors: const [_iconTeal, _iconCyan],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Column(
              children: [
                Text(
                  'You Are Protected',
                  style: AppTheme.headingLarge.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  'Help is on the way. This feeling will pass.',
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textPrimary.withOpacity(0.85),
                    fontSize: 14,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmergencyBlinkingOverlay() {
    return _EmergencyBlinkingOverlay();
  }
}

class _EmergencyBlinkingOverlay extends StatefulWidget {
  @override
  _EmergencyBlinkingOverlayState createState() =>
      _EmergencyBlinkingOverlayState();
}

class _EmergencyBlinkingOverlayState extends State<_EmergencyBlinkingOverlay>
    with TickerProviderStateMixin {
  late AnimationController _animationController;

  // 4-7-8 breathing technique
  static const double _inhaleTime = 4.0;
  static const double _holdTime = 7.0;
  static const double _exhaleTime = 8.0;
  static const double _cycleSeconds = _inhaleTime + _holdTime + _exhaleTime;
  static const int _cycleMilliseconds = 19000;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: _cycleMilliseconds),
      vsync: this,
    );

    // Start the repeating animation
    _animationController.repeat();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  double _breathProgress(double seconds) {
    // Inhale -> hold -> exhale (repeating)
    if (seconds < _inhaleTime) {
      final t = (seconds / _inhaleTime).clamp(0.0, 1.0);
      return Curves.easeInOut.transform(t);
    }
    if (seconds < _inhaleTime + _holdTime) {
      return 1.0;
    }
    if (seconds < _cycleSeconds) {
      final exhaleSeconds = seconds - (_inhaleTime + _holdTime);
      final t = (exhaleSeconds / _exhaleTime).clamp(0.0, 1.0);
      return 1.0 - Curves.easeInOut.transform(t);
    }
    return 0.0;
  }

  void _openCalmingVideo(BuildContext context) {
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (context) =>
          const _CalmingVideoDialog(storagePath: _calmingVideoStoragePath),
    );
  }

  Widget _buildWatchCalmingVideoButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => _openCalmingVideo(context),
        icon: const Icon(
          Icons.play_circle_fill,
          color: Color(0xFF7ED9FF),
          size: 22,
        ),
        label: const Text(
          'Watch Calming Video',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: Colors.white.withOpacity(0.08),
          side: const BorderSide(color: Color(0xFF7B6CFF), width: 1.4),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: const StadiumBorder(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<EmergencyController>();

    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Obx(() {
          final stats = controller.milestoneStats;
          final isStatsLoading = controller.isLoadingStats.value;
          final sobrietyDays = (stats['sobrietyDays'] ?? 0) as int;
          final gratitude = (stats['gratitudePostsCount'] ?? 0) as int;
          final vault = (stats['vaultEntries'] ?? 0) as int;
          final hasRealStats = stats.isNotEmpty && !isStatsLoading;

          final breathSeconds = _animationController.value * _cycleSeconds;
          final breathProgress = _breathProgress(breathSeconds);

          final isHolding =
              breathSeconds >= _inhaleTime &&
              breathSeconds < (_inhaleTime + _holdTime);
          final holdSeconds = isHolding ? (breathSeconds - _inhaleTime) : 0.0;
          // Subtle "breathing" motion during hold so it doesn't feel frozen/laggy (no sideways wobble).
          final holdWave = isHolding
              ? math.sin(holdSeconds * 2 * math.pi / 2.6)
              : 0.0;
          final flowerScale = isHolding ? (1.0 + 0.012 * holdWave) : 1.0;
          final flowerOpacityFactor = isHolding
              ? (0.96 + 0.04 * (0.5 + 0.5 * holdWave))
              : 1.0;

          // Petal animation sizing tuned for this overlay card.
          // Keep the same min/max ratio as the Apple Watch-like animation (~0.25).
          const minPetal = 28.0;
          const maxPetal = 110.0;
          final petalSize =
              lerpDouble(minPetal, maxPetal, breathProgress) ?? minPetal;

          final isExhaling =
              breathSeconds >= (_inhaleTime + _holdTime) &&
              breathSeconds < _cycleSeconds;
          final exhaleT = isExhaling
              ? ((breathSeconds - (_inhaleTime + _holdTime)) / _exhaleTime)
                    .clamp(0.0, 1.0)
              : 0.0;
          final ghostOpacity = isExhaling
              ? (exhaleT < 0.2
                    ? 0.8
                    : lerpDouble(
                        0.8,
                        0.0,
                        ((exhaleT - 0.2) / 0.6).clamp(0.0, 1.0),
                      )!)
              : 0.0;
          final ghostBlur = isExhaling
              ? lerpDouble(0.0, 30.0, ((exhaleT - 0.2) / 0.6).clamp(0.0, 1.0))!
              : 0.0;
          final ghostSize = isExhaling
              ? lerpDouble(maxPetal * 0.99, maxPetal * 0.95, exhaleT) ??
                    (maxPetal * 0.99)
              : 0.0;

          return Stack(
            children: [
              GestureDetector(
                onTap: () {
                  // Stop blinking when user taps anywhere on the screen
                  controller.stopEmergencyBlinking();
                },
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(0),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                          child: Container(
                            color: Colors.black.withOpacity(0.65),
                          ),
                        ),
                      ),
                    ),
                    Container(
                      width: double.infinity,
                      height: double.infinity,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFF0B1D2E).withOpacity(0.85),
                            const Color(0xFF0A6E6E).withOpacity(0.7),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.65),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.6),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(
                                  0xFF0A6E6E,
                                ).withOpacity(0.22),
                                blurRadius: 18,
                                spreadRadius: 3,
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Stack(
                                alignment: Alignment.center,
                                children: [
                                  Transform.scale(
                                    scale: flowerScale,
                                    child: BreathPetals(
                                      canvasSize: 256,
                                      petalSize: petalSize,
                                      separation: breathProgress,
                                      opacityFactor: flowerOpacityFactor,
                                      ghostSize: ghostSize,
                                      ghostBlur: ghostBlur,
                                      ghostOpacity: ghostOpacity,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'BREATHE WITH ME',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.3,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _buildPhaseText(_animationController),
                              const SizedBox(height: 16),
                              _buildWatchCalmingVideoButton(context),
                              const SizedBox(height: 12),
                              Align(
                                alignment: Alignment.center,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 320,
                                  ),
                                  child: SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.redAccent,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 12,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                      ),
                                      onPressed: controller.sendDistressNow,
                                      child: const Text(
                                        'Send emergency alert now',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.16),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.35),
                                  ),
                                ),
                                child: Column(
                                  children: const [
                                    Text(
                                      'Tap anywhere to stop',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'SOS + Override notifications are being sent',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Floating stats card at bottom center
              Positioned(
                left: 16,
                right: 16,
                bottom: 40,
                child: Center(
                  child: AnimatedOpacity(
                    opacity: hasRealStats ? 1 : 0.9,
                    duration: const Duration(milliseconds: 250),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(
                          hasRealStats ? 0.95 : 0.9,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white70, width: 0.8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.15),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: hasRealStats
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Your progress anchors',
                                  style: TextStyle(
                                    color: Colors.black87,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  alignment: WrapAlignment.center,
                                  children: [
                                    _miniStat('Sobriety', '$sobrietyDays days'),
                                    _miniStat('Gratitude', '$gratitude posts'),
                                    _miniStat('Vault', '$vault entries'),
                                  ],
                                ),
                              ],
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  isStatsLoading
                                      ? 'Loading your growth stats...'
                                      : 'No stats yet. Retry?',
                                  style: const TextStyle(
                                    color: Colors.black87,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                TextButton(
                                  onPressed: controller.refreshMilestoneStats,
                                  child: const Text(
                                    'Retry',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
            ],
          );
        });
      },
    );
  }
}

Widget _miniStat(String label, String value) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.black.withOpacity(0.08), width: 0.8),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.black87,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(color: Colors.black54, fontSize: 12),
        ),
      ],
    ),
  );
}

Widget _buildPhaseText(AnimationController controller) {
  return AnimatedBuilder(
    animation: controller,
    builder: (context, child) {
      // 4-7-8 breathing technique (match overlay timing)
      const double inhaleTime = 4.0;
      const double holdTime = 7.0;
      const double exhaleTime = 8.0;
      const double cycle = inhaleTime + holdTime + exhaleTime;
      final t = controller.value * cycle;

      String phase = 'Breathe';
      int remaining = 0;
      int countdown(double duration, double elapsed) {
        final remainingSeconds = (duration - elapsed).ceil();
        return remainingSeconds < 1 ? 1 : remainingSeconds;
      }
      if (t < inhaleTime) {
        phase = 'Now inhale...';
        remaining = countdown(inhaleTime, t);
      } else if (t < inhaleTime + holdTime) {
        phase = 'Hold...';
        remaining = countdown(holdTime, t - inhaleTime);
      } else if (t < cycle) {
        phase = 'Now exhale...';
        remaining = countdown(exhaleTime, t - inhaleTime - holdTime);
      }
      return Text(
        remaining > 0 ? '$phase - ${remaining}s' : phase,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      );
    },
  );
}

class _CalmingVideoDialog extends StatefulWidget {
  const _CalmingVideoDialog({required this.storagePath});

  final String storagePath;

  @override
  State<_CalmingVideoDialog> createState() => _CalmingVideoDialogState();
}

class _CalmingVideoDialogState extends State<_CalmingVideoDialog> {
  VideoPlayerController? _controller;
  late final Future<void> _initialization;
  late final EmergencyController _emergencyController;

  Future<String> _resolvePlaybackUrl(String raw) async {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      throw StateError('Missing calming video path.');
    }

    final lower = trimmed.toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return trimmed;
    }

    if (lower.startsWith('gs://')) {
      return FirebaseStorage.instance.refFromURL(trimmed).getDownloadURL();
    }

    final storagePath = trimmed.startsWith('/') ? trimmed.substring(1) : trimmed;
    return FirebaseStorage.instance.ref(storagePath).getDownloadURL();
  }

  @override
  void initState() {
    super.initState();
    _emergencyController = Get.find<EmergencyController>();
    _emergencyController.pauseSoothingTrack();

    _initialization = _resolvePlaybackUrl(widget.storagePath).then((url) async {
      final controller = VideoPlayerController.networkUrl(Uri.parse(url));
      _controller = controller;
      await controller.initialize();
      await controller.setLooping(true);
      if (!mounted) return;
      setState(() {});
      await controller.play();
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    _emergencyController.resumeSoothingTrack();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.black87,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Stack(
          children: [
            FutureBuilder<void>(
              future: _initialization,
              builder: (context, snapshot) {
                final controller = _controller;
                if (snapshot.connectionState == ConnectionState.done) {
                  if (controller == null || !controller.value.isInitialized) {
                    return Container(
                      padding: const EdgeInsets.all(24),
                      alignment: Alignment.center,
                      child: const Text(
                        'Unable to load video',
                        style: TextStyle(color: Colors.white),
                        textAlign: TextAlign.center,
                      ),
                    );
                  }
                  final aspectRatio = controller.value.aspectRatio == 0
                      ? 16 / 9
                      : controller.value.aspectRatio;
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: AspectRatio(
                      aspectRatio: aspectRatio,
                      child: VideoPlayer(controller),
                    ),
                  );
                }
                if (snapshot.hasError) {
                  return Container(
                    padding: const EdgeInsets.all(24),
                    alignment: Alignment.center,
                    child: const Text(
                      'Unable to load video',
                      style: TextStyle(color: Colors.white),
                      textAlign: TextAlign.center,
                    ),
                  );
                }
                return const SizedBox(
                  height: 220,
                  child: Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
                );
              },
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Positioned(
              bottom: 8,
              right: 8,
              child: IconButton(
                icon: Icon(
                  (_controller?.value.isPlaying ?? false)
                      ? Icons.pause_circle
                      : Icons.play_circle,
                  color: Colors.white,
                  size: 36,
                ),
                onPressed: () {
                  final controller = _controller;
                  if (controller == null || !controller.value.isInitialized) {
                    return;
                  }
                  setState(() {
                    if (controller.value.isPlaying) {
                      controller.pause();
                    } else {
                      controller.play();
                    }
                  });
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
