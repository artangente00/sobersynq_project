// lib/features/voice_mode/presentation/widgets/celion_avatar.dart
//
// CelionAvatar — Rive animated avatar with graceful fallback
//
// When celion_avatar.riv is present, drives the Rive state machine:
//   CelionStateMachine → isListening, isSpeaking, visemeTrigger, visemeIndex
//
// When the file is absent (before Anne delivers it), shows an animated
// gradient circle. The app never crashes — just swap in the .riv file.
//
// Expose updateViseme(int) via GlobalKey<CelionAvatarState> so
// CelionAudioPlayer can drive lip-sync at ~60 fps.

import 'package:flutter/material.dart';
import 'package:rive/rive.dart' hide LinearGradient, RadialGradient;
import '../../../../../core/models/celion_models.dart';
import '../../../../../core/theme/app_theme.dart';

class CelionAvatar extends StatefulWidget {
  final VoiceState voiceState;
  final double size;

  const CelionAvatar({
    super.key,
    required this.voiceState,
    this.size = 220,
  });

  @override
  State<CelionAvatar> createState() => CelionAvatarState();
}

class CelionAvatarState extends State<CelionAvatar>
    with SingleTickerProviderStateMixin {
  // ─── Rive inputs ───────────────────────────────────────────────────
  SMIBool? _isListeningInput;
  SMIBool? _isSpeakingInput;
  SMITrigger? _visemeTrigger;
  SMINumber? _visemeIndex;
  bool _riveLoaded = false;
  bool _riveError = false;

  // ─── Fallback animation ────────────────────────────────────────────
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  // ─── Called by CelionAudioPlayer every ~16 ms ─────────────────────
  void updateViseme(int index) {
    if (!_riveLoaded) return;
    _visemeIndex?.change(index.toDouble());
    _visemeTrigger?.fire();
  }

  void _onRiveInit(Artboard artboard) {
    final controller = StateMachineController.fromArtboard(
      artboard,
      'CelionStateMachine',
    );
    if (controller == null) {
      setState(() => _riveError = true);
      return;
    }
    artboard.addController(controller);
    _isListeningInput =
        controller.findInput<bool>('isListening') as SMIBool?;
    _isSpeakingInput =
        controller.findInput<bool>('isSpeaking') as SMIBool?;
    _visemeTrigger =
        controller.findInput<bool>('visemeTrigger') as SMITrigger?;
    _visemeIndex =
        controller.findInput<double>('visemeIndex') as SMINumber?;
    setState(() => _riveLoaded = true);
    _syncRiveState();
  }

  void _syncRiveState() {
    final listening = widget.voiceState == VoiceState.listening ||
        widget.voiceState == VoiceState.standby;
    final speaking = widget.voiceState == VoiceState.speaking;
    _isListeningInput?.change(listening);
    _isSpeakingInput?.change(speaking);
  }

  @override
  void didUpdateWidget(CelionAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_riveLoaded) _syncRiveState();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: _riveError || !_riveLoaded
          ? _FallbackAvatar(
              voiceState: widget.voiceState,
              size: widget.size,
              pulseController: _pulseController,
              onRiveError: _riveError,
            )
          : RiveAnimation.asset(
              'assets/animations/celion_avatar.riv',
              onInit: _onRiveInit,
            ),
    );
  }
}

// ─── Fallback avatar ────────────────────────────────────────────────────────
// Shown while .riv file is absent or state machine lookup fails.

class _FallbackAvatar extends StatelessWidget {
  final VoiceState voiceState;
  final double size;
  final AnimationController pulseController;
  final bool onRiveError;

  const _FallbackAvatar({
    required this.voiceState,
    required this.size,
    required this.pulseController,
    required this.onRiveError,
  });

  @override
  Widget build(BuildContext context) {
    final isSpeaking = voiceState == VoiceState.speaking;
    final isActive = voiceState.isActive;

    return AnimatedBuilder(
      animation: pulseController,
      builder: (_, __) {
        final glowScale = isActive
            ? 1.0 + 0.08 * pulseController.value
            : 1.0;

        return Stack(
          alignment: Alignment.center,
          children: [
            // Outer glow ring
            if (isActive)
              Transform.scale(
                scale: glowScale,
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppTheme.accentPurple.withOpacity(
                          isSpeaking
                              ? 0.25 + 0.15 * pulseController.value
                              : 0.12 + 0.08 * pulseController.value,
                        ),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

            // Avatar circle
            Container(
              width: size * 0.72,
              height: size * 0.72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [AppTheme.primaryPurple, AppTheme.accentPurple],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: AppTheme.accentPurple.withOpacity(0.4),
                          blurRadius: 24,
                          spreadRadius: 4,
                        ),
                      ]
                    : [],
              ),
              child: Center(
                child: Text(
                  'C',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: size * 0.28,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
