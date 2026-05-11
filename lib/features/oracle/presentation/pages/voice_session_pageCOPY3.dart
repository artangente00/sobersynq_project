import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart';
import 'sos_support_page.dart';
import '../controllers/oracle_controller.dart';
import '../widgets/orb_wave_viz.dart';
import '../widgets/blue_aura_breath.dart';
import '../widgets/triquetra_icon.dart';
// ✅ NEW: Import subscription manager
import '../../../subscription/services/subscription_manager.dart';

class VoiceSessionPage extends StatefulWidget {
  const VoiceSessionPage({super.key});

  @override
  State<VoiceSessionPage> createState() => _VoiceSessionPageState();
}

class _VoiceSessionPageState extends State<VoiceSessionPage> {
  late final OracleController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.find<OracleController>();
    controller.setOracleViewActive(true);

    Future.microtask(() async {
      // ✅ NEW: Check Celion usage before starting voice mode
      final subManager = Get.find<SubscriptionManager>();
      final canUse = await subManager.useCelion();

      if (!canUse) {
        if (mounted) {
          Get.back(closeOverlays: true);
          Get.snackbar(
            'Celion Limit Reached',
            'You\'ve used all your daily conversations. Upgrade for more!',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: const Color(0xFFFF9800),
            colorText: Colors.white,
            duration: const Duration(seconds: 3),
          );
        }
        return;
      }

      final allowed = await controller.enableVoiceMode(autoStart: true);
      if (!allowed) {
        if (mounted) Get.back(closeOverlays: true);
        return;
      }
    });
  }

  @override
  void dispose() {
    controller.setOracleViewActive(false);
    controller.disableVoiceMode();
    super.dispose();
  }

  Future<void> _handleBack(BuildContext context) async {
    Get.closeAllSnackbars();
    await controller.disableVoiceMode();

    if (!mounted) return;

    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Get.back(closeOverlays: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;
        await _handleBack(context);
      },
      child: Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        body: SafeArea(
          child: Stack(
            children: [
              Positioned(
                top: UiScale.s(12),
                left: UiScale.s(16),
                right: UiScale.s(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    InkWell(
                      onTap: () => _handleBack(context),
                      borderRadius: BorderRadius.circular(UiScale.s(12)),
                      child: Container(
                        padding: EdgeInsets.all(UiScale.s(8)),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.10),
                          borderRadius: BorderRadius.circular(UiScale.s(12)),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.15),
                          ),
                        ),
                        child: Icon(
                          Icons.arrow_back_ios_new,
                          color: Colors.white,
                          size: UiScale.s(20),
                        ),
                      ),
                    ),

                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Get.to(() => const SosSupportPage()),
                      child: Container(
                        width: UiScale.s(56),
                        height: UiScale.s(56),
                        padding: EdgeInsets.all(UiScale.s(10)),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.06),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.12),
                          ),
                        ),
                        child: SvgPicture.asset(
                          'assets/icons/SOS.svg',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Obx(() {
                final listening = controller.listeningState.value;
                final autoListen = controller.voiceAutoListenEnabled.value;
                final speaking = controller.isCelionSpeaking.value;
                final level = controller.speechLevel.value;

                final status = speaking
                    ? 'Celion is speaking...'
                    : (autoListen
                          ? 'Auto listening...'
                          : (listening
                                ? 'Listening to you...'
                                : 'Tap mic to unmute'));

                return Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Spacer(),
                    SizedBox(
                      width: 230,
                      height: 230,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          BlueAuraBreath(size: 230, isActive: speaking),
                          OrbWaveViz(
                            size: 230,
                            isActive: speaking,
                            level: level,
                          ),
                          const TriquetraIcon(size: 120),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Voice Session',
                      style: AppTheme.headingMedium.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      status,
                      style: AppTheme.bodyMedium.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 32.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Obx(() {
                            final muted = controller.micMuted.value;
                            return _circleButton(
                              icon: muted ? Icons.mic_off : Icons.mic,
                              label: muted ? 'Mic Off' : 'Mic On',
                              active: muted,
                              onTap: controller.toggleMicMute,
                            );
                          }),
                          const SizedBox(width: 28),
                          _circleButton(
                            icon: Icons.close,
                            label: 'End Session',
                            active: false,
                            onTap: () async {
                              await controller.disableVoiceMode();
                              if (!mounted) return;

                              if (Navigator.canPop(context)) {
                                Navigator.pop(context);
                              } else {
                                Get.back(closeOverlays: true);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _circleButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool active = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? Colors.white.withOpacity(0.15) : Colors.white10,
              border: Border.all(
                color: active ? Colors.white : Colors.white30,
                width: 1.4,
              ),
            ),
            child: Icon(icon, color: Colors.white, size: 26),
          ),
          const SizedBox(height: 8),
          Text(label, style: AppTheme.bodyMedium.copyWith(color: Colors.white)),
        ],
      ),
    );
  }
}
