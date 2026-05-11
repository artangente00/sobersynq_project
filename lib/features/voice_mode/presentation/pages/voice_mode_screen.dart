// lib/features/voice_mode/presentation/pages/voice_mode_screen.dart
//
// VoiceModeScreen — full-screen intimate voice conversation with Celion
//
// Dark, ambient UI centered on the avatar. The user taps the mic button
// to speak; Celion responds via Google TTS (or flutter_tts fallback)
// with the avatar's mouth animating via Rive visemes.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../../core/models/celion_models.dart';
import '../../../../core/theme/app_theme.dart';
import '../controllers/voice_mode_controller.dart';
import '../widgets/celion_avatar.dart';
import '../../../celion_chat/presentation/widgets/crisis_banner.dart';
import '../../../celion_chat/presentation/widgets/mode_pill.dart';

class VoiceModeScreen extends StatefulWidget {
  final bool autoStartListening;

  const VoiceModeScreen({super.key, this.autoStartListening = false});

  @override
  State<VoiceModeScreen> createState() => _VoiceModeScreenState();
}

class _VoiceModeScreenState extends State<VoiceModeScreen>
    with SingleTickerProviderStateMixin {
  late final VoiceModeController _controller;
  final GlobalKey<CelionAvatarState> _avatarKey = GlobalKey();
  late final AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _controller = Get.put(VoiceModeController());

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    // Wire avatar lip-sync
    _controller.onViseme = (idx) {
      _avatarKey.currentState?.updateViseme(idx);
    };

    // Start / stop waveform based on recording state
    ever(_controller.voiceState, (VoiceState state) {
      if (state == VoiceState.listening) {
        _waveController.repeat(reverse: true);
      } else if (state != VoiceState.speaking) {
        _waveController.stop();
        _waveController.reset();
      }
    });

    if (widget.autoStartListening) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _controller.startListening();
      });
    }
  }

  @override
  void dispose() {
    _waveController.dispose();
    Get.delete<VoiceModeController>();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Stack(
        children: [
          // Ambient glow background
          Obx(() => _AmbientBackground(
                voiceState: _controller.voiceState.value,
              )),

          SafeArea(
            child: Column(
              children: [
                // App bar
                Obx(() => _VoiceAppBar(
                      mode: _controller.activeMode.value,
                      onClose: () => Get.back(),
                      onModeChanged: _controller.setMode,
                    )),

                // Crisis banner
                Obx(() => CrisisBanner(
                      level: _controller.crisisLevel.value,
                    )),

                const Spacer(),

                // Avatar
                Obx(() => CelionAvatar(
                      key: _avatarKey,
                      voiceState: _controller.voiceState.value,
                      size: 220,
                    )),

                const SizedBox(height: 32),

                // Response area
                Obx(() => _ResponseArea(
                      transcribedText: _controller.transcribedText.value,
                      celionResponse: _controller.celionResponse.value,
                      isLoading: _controller.isLoading.value,
                      voiceState: _controller.voiceState.value,
                    )),

                const Spacer(),

                // Waveform + mic button
                _MicSection(
                  controller: _controller,
                  waveController: _waveController,
                ),

                const SizedBox(height: 48),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Ambient Background ─────────────────────────────────────────────────────

class _AmbientBackground extends StatelessWidget {
  final VoiceState voiceState;
  const _AmbientBackground({required this.voiceState});

  @override
  Widget build(BuildContext context) {
    final isSpeaking = voiceState == VoiceState.speaking;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 600),
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.3),
          radius: 1.2,
          colors: [
            AppTheme.accentPurple.withOpacity(isSpeaking ? 0.08 : 0.03),
            AppTheme.backgroundColor,
          ],
        ),
      ),
    );
  }
}

// ─── Voice App Bar ──────────────────────────────────────────────────────────

class _VoiceAppBar extends StatelessWidget {
  final CelionMode mode;
  final VoidCallback onClose;
  final ValueChanged<CelionMode> onModeChanged;

  const _VoiceAppBar({
    required this.mode,
    required this.onClose,
    required this.onModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          GestureDetector(
            onTap: onClose,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white12),
              ),
              child: const Icon(
                Icons.keyboard_arrow_down,
                color: Colors.white54,
                size: 20,
              ),
            ),
          ),
          const Spacer(),
          Text(
            'Voice Mode',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          ModePill(
            activeMode: mode,
            onModeChanged: onModeChanged,
          ),
        ],
      ),
    );
  }
}

// ─── Response Area ──────────────────────────────────────────────────────────

class _ResponseArea extends StatelessWidget {
  final String? transcribedText;
  final String? celionResponse;
  final bool isLoading;
  final VoiceState voiceState;

  const _ResponseArea({
    this.transcribedText,
    this.celionResponse,
    required this.isLoading,
    required this.voiceState,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          // User transcript
          if (transcribedText != null)
            AnimatedOpacity(
              opacity: 1.0,
              duration: const Duration(milliseconds: 300),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.accentPurple.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border:
                      Border.all(color: AppTheme.accentPurple.withOpacity(0.2)),
                ),
                child: Text(
                  '"$transcribedText"',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),

          const SizedBox(height: 16),

          // Loading indicator
          if (isLoading)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppTheme.accentPurple,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'Celion is thinking...',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            )
          else if (celionResponse != null)
            Text(
              celionResponse!,
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                height: 1.6,
              ),
              textAlign: TextAlign.center,
              maxLines: 6,
              overflow: TextOverflow.ellipsis,
            )
          else if (voiceState == VoiceState.standby ||
              voiceState == VoiceState.listening)
            Text(
              voiceState == VoiceState.listening
                  ? 'Hearing you...'
                  : "I'm listening...",
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 14,
                fontStyle: FontStyle.italic,
              ),
            ),
        ],
      ),
    );
  }
}

// ─── Mic Section ────────────────────────────────────────────────────────────

class _MicSection extends StatelessWidget {
  final VoiceModeController controller;
  final AnimationController waveController;

  const _MicSection({
    required this.controller,
    required this.waveController,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final voiceState = controller.voiceState.value;
      final isRecording = voiceState == VoiceState.listening;
      final isSpeaking = voiceState == VoiceState.speaking;

      return Column(
        children: [
          // Waveform bars
          SizedBox(
            height: 48,
            child: isRecording || isSpeaking
                ? AnimatedBuilder(
                    animation: waveController,
                    builder: (_, __) => Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(16, (i) {
                        final barH = (isRecording ? 8.0 : 4.0) +
                            (i % 3 == 0
                                ? 20
                                : i % 2 == 0
                                    ? 12
                                    : 6) *
                                (0.6 + 0.4 * waveController.value);
                        return Container(
                          width: 3,
                          height: barH,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.accentPurple
                                .withOpacity(0.6 + (i % 3) * 0.1),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        );
                      }),
                    ),
                  )
                : const SizedBox.shrink(),
          ),

          const SizedBox(height: 16),

          // Mic button
          GestureDetector(
            onTap: isSpeaking
                ? null
                : () {
                    HapticFeedback.mediumImpact();
                    if (isRecording) {
                      controller.stopListening();
                    } else {
                      controller.startListening();
                    }
                  },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: isRecording ? 80 : 72,
              height: isRecording ? 80 : 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: isRecording || isSpeaking
                    ? null
                    : LinearGradient(
                        colors: [
                          AppTheme.primaryPurple,
                          AppTheme.accentPurple
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                color: isRecording
                    ? Colors.red.shade900.withOpacity(0.2)
                    : isSpeaking
                        ? Colors.white12
                        : null,
                border: Border.all(
                  color: isRecording
                      ? Colors.red.shade400
                      : isSpeaking
                          ? Colors.white24
                          : AppTheme.accentPurple,
                  width: 2,
                ),
                boxShadow: isRecording || isSpeaking
                    ? []
                    : [
                        BoxShadow(
                          color: AppTheme.accentPurple.withOpacity(0.4),
                          blurRadius: 24,
                          spreadRadius: 4,
                        ),
                      ],
              ),
              child: Icon(
                isRecording
                    ? Icons.stop_rounded
                    : isSpeaking
                        ? Icons.volume_up_rounded
                        : Icons.mic_rounded,
                color: isRecording ? Colors.red.shade400 : Colors.white,
                size: 32,
              ),
            ),
          ),

          const SizedBox(height: 12),

          Text(
            isRecording
                ? 'Tap to stop'
                : isSpeaking
                    ? 'Celion is speaking...'
                    : 'Tap to speak',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 13,
            ),
          ),
        ],
      );
    });
  }
}
