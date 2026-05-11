import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart';
import '../../../../routes/app_routes.dart';
import 'sos_support_page.dart';
import '../controllers/oracle_controller.dart';
import '../widgets/orb_wave_viz.dart';
import '../widgets/blue_aura_breath.dart';
import '../widgets/triquetra_icon.dart';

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
      final allowed = await controller.enableVoiceMode(autoStart: true);
      if (!allowed) {
        if (mounted) Get.back();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              top: UiScale.s(6),
              right: UiScale.s(16),
              child: GestureDetector(
                onTap: () => Get.to(() => const SosSupportPage()),
                child: Container(
                  width: UiScale.s(60),
                  height: UiScale.s(60),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.transparent,
                  ),
                  padding: EdgeInsets.all(UiScale.s(10)),
                  child: SvgPicture.asset(
                    'assets/icons/SOS.svg',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
            Positioned(
              top: UiScale.s(12),
              left: UiScale.s(16),
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () async {
                  await controller.disableVoiceMode();
                  Get.back();
                },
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
                        OrbWaveViz(size: 230, isActive: speaking, level: level),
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
                            Get.back();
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
