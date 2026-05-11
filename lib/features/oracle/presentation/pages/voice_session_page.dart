import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart';
import 'sos_support_page.dart';
import '../controllers/oracle_controller.dart';
import '../widgets/synq_speaking_wave.dart';
import '../../../subscription/services/subscription_manager.dart';
import '../../../subscription/models/subscription_models.dart';

class VoiceSessionPage extends StatefulWidget {
  const VoiceSessionPage({super.key});

  @override
  State<VoiceSessionPage> createState() => _VoiceSessionPageState();
}

class _VoiceSessionPageState extends State<VoiceSessionPage> {
  late final OracleController controller;

  double _audioLevel = 0.0;
  Timer? _levelTimer;
  double _levelTarget = 0.5;
  final Random _rng = Random();
  Worker? _speakingWorker;

  @override
  void initState() {
    super.initState();
    controller = Get.find<OracleController>();
    controller.setOracleViewActive(true);

    _speakingWorker = ever(controller.isCelionSpeaking, (bool speaking) {
      if (speaking)
        _startFakeLevels();
      else
        _stopFakeLevels();
    });

    Future.microtask(() async {
      final subManager = Get.find<SubscriptionManager>();
      final canUse = await subManager.useCelion();

      if (!canUse) {
        if (mounted) {
          _showLimitReached();
          Get.back(closeOverlays: true);
        }
        return;
      }

      final allowed = await controller.enableVoiceMode(autoStart: true);
      if (!allowed) {
        if (mounted) Get.back(closeOverlays: true);
        return;
      }

      // Celion speaks first with a randomised greeting
      await controller.sendVoiceGreeting();
    });
  }

  @override
  void deactivate() {
    // Fire async cleanup here — deactivate() runs before dispose() and before
    // the widget is removed from the tree, giving the teardown a head start.
    controller.disableVoiceMode();
    super.deactivate();
  }

  @override
  void dispose() {
    _speakingWorker?.dispose();
    _levelTimer?.cancel();
    controller.setOracleViewActive(false);
    // disableVoiceMode() was already fired in deactivate().
    super.dispose();
  }

  void _startFakeLevels() {
    _levelTimer?.cancel();
    _levelTarget = 0.5;
    _levelTimer = Timer.periodic(const Duration(milliseconds: 90), (_) {
      if (!mounted) return;
      if (_rng.nextDouble() < 0.15) {
        _levelTarget = 0.3 + _rng.nextDouble() * 0.7;
      }
      if (_rng.nextDouble() < 0.08) _levelTarget *= 0.3; // simulate pause
      _audioLevel += (_levelTarget - _audioLevel) * 0.25;
      _audioLevel += (_rng.nextDouble() - 0.5) * 0.08;
      _audioLevel = _audioLevel.clamp(0.15, 1.0);
      setState(() {});
    });
  }

  void _stopFakeLevels() {
    _levelTimer?.cancel();
    _levelTimer = Timer.periodic(const Duration(milliseconds: 60), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      _audioLevel *= 0.7;
      if (_audioLevel < 0.05) {
        _audioLevel = 0.0;
        timer.cancel();
      }
      setState(() {});
    });
  }

  void _showLimitReached() {
    final subManager = Get.find<SubscriptionManager>();
    final subscription = subManager.currentSubscription.value;
    final tier = subscription.tier;

    String message;
    if (tier == SubscriptionTier.free) {
      message =
          'You\'ve used all 3 daily Celion conversations.\n\n'
          'Upgrade to Premium for 20 conversations per day, or Wearables for unlimited access!';
    } else if (tier == SubscriptionTier.premium) {
      message =
          'You\'ve used all 20 daily Celion conversations.\n\n'
          'Upgrade to Wearables for unlimited access!';
    } else {
      message = 'Celion limit reached. Please try again later.';
    }

    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1A1A1A), Color(0xFF2D1B69)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFF8B5CF6).withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.chat_bubble_outline,
                size: 64,
                color: Color(0xFF8B5CF6),
              ),
              const SizedBox(height: 16),
              const Text(
                'Celion Limit Reached',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                style: const TextStyle(color: Colors.white70, fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Get.back();
                    Get.toNamed('/paywall');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF8B5CF6),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Upgrade Now',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  Get.back();
                },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 24,
                  ),
                ),
                child: const Text(
                  'Later',
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: true,
    );
  }

  Future<void> _handleBack(BuildContext context) async {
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
        body: MediaQuery(
          data: UiScale.enforceStableMediaQuery(MediaQuery.of(context)),
          child: Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage(
                  'assets/icons/ChatGPT Image Mar 3, 2026, 10_51_46 AM.png',
                ),
                fit: BoxFit.cover,
              ),
            ),
            child: SafeArea(
              child: Obx(() {
                final screenH = MediaQuery.of(context).size.height;
                final screenW = MediaQuery.of(context).size.width;
                final compact = screenH < 780;
                final topButtonSize = compact ? UiScale.s(50) : UiScale.s(56);
                // Wave fills most of the screen width, capped at 58% of height
                final logoSize = min(screenW * 0.88, screenH * 0.58);
                final titleSize = compact ? UiScale.s(22) : UiScale.s(25);
                final statusSize = compact ? UiScale.s(12) : UiScale.s(14);
                final actionIconSize = compact ? UiScale.s(62) : UiScale.s(72);
                final actionLabelSize = compact
                    ? UiScale.s(11.5)
                    : UiScale.s(12.5);

                final listening = controller.listeningState.value;
                final autoListen = controller.voiceAutoListenEnabled.value;
                final speaking = controller.isCelionSpeaking.value;
                final thinking = controller.isCelionThinking.value;
                final muted = controller.micMuted.value;

                final status = muted
                    ? 'Tap mic to unmute'
                    : speaking
                    ? 'Celion is speaking...'
                    : thinking
                    ? 'Celion is thinking...'
                    : (autoListen
                          ? 'Auto listening...'
                          : (listening
                                ? 'Listening to you...'
                                : 'Tap mic to unmute'));

                return Padding(
                  padding: EdgeInsets.fromLTRB(
                    UiScale.s(16),
                    UiScale.s(8),
                    UiScale.s(16),
                    UiScale.s(8),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          GestureDetector(
                            onTap: () => _handleBack(context),
                            child: Container(
                              width: topButtonSize,
                              height: topButtonSize,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(
                                  UiScale.s(20),
                                ),
                                color: const Color(0x22394F9F),
                                border: Border.all(
                                  color: const Color(0x66A9B8FF),
                                  width: 1.2,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.arrow_back_ios_new_rounded,
                                color: const Color(0xFFE9EEFF),
                                size: compact ? UiScale.s(20) : UiScale.s(24),
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => Get.to(() => const SosSupportPage()),
                            child: Image.asset(
                              'assets/icons/oracle_crops/sos_tight.png',
                              width: topButtonSize,
                              height: topButtonSize,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: UiScale.s(4)),
                      SynqSpeakingWave(
                        isSpeaking: speaking,
                        level: _audioLevel,
                        size: logoSize,
                        logo: const AssetImage(
                          'assets/icons/oracle_crops/voice_celion_logo_tight.png',
                        ),
                      ),
                      SizedBox(height: UiScale.s(8)),
                      Text(
                        'Voice Session',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: titleSize,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: UiScale.s(4)),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: thinking
                            ? Column(
                                key: const ValueKey('thinking'),
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    status,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: const Color(0xFFD3DAF6),
                                      fontSize: statusSize,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  SizedBox(height: UiScale.s(10)),
                                  const _VoiceThinkingDots(),
                                ],
                              )
                            : Text(
                                key: const ValueKey('status'),
                                status,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: const Color(0xFFD3DAF6),
                                  fontSize: statusSize,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                      ),
                      const Spacer(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _controlButton(
                            muted: muted,
                            label: muted ? 'Mic Off' : 'Mic On',
                            onTap: controller.toggleMicMute,
                            iconSize: actionIconSize,
                            labelSize: actionLabelSize,
                          ),
                          _controlButton(
                            muted: false,
                            label: 'End Session',
                            onTap: () async {
                              await controller.disableVoiceMode();
                              if (!mounted) return;
                              if (Navigator.canPop(context)) {
                                Navigator.pop(context);
                              } else {
                                Get.back(closeOverlays: true);
                              }
                            },
                            iconSize: actionIconSize,
                            labelSize: actionLabelSize,
                            forceCloseIcon: true,
                          ),
                        ],
                      ),
                      SizedBox(height: compact ? UiScale.s(4) : UiScale.s(8)),
                    ],
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  Widget _controlButton({
    required bool muted,
    required String label,
    required VoidCallback onTap,
    required double iconSize,
    required double labelSize,
    bool forceCloseIcon = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          SizedBox(
            width: iconSize,
            height: iconSize,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF7F4CFF), Color(0xFF3DA8FF)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF69A8FF).withValues(alpha: 0.35),
                    blurRadius: 14,
                    spreadRadius: 1,
                  ),
                ],
              ),
              padding: EdgeInsets.all(UiScale.s(2.2)),
              child: Container(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF3B2D86), Color(0xFF222461)],
                  ),
                ),
                child: Icon(
                  forceCloseIcon
                      ? Icons.close_rounded
                      : (muted ? Icons.mic_off_rounded : Icons.mic_rounded),
                  color: const Color(0xFFE7EEFF),
                  size: forceCloseIcon ? iconSize * 0.42 : iconSize * 0.38,
                ),
              ),
            ),
          ),
          SizedBox(height: UiScale.s(6)),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: labelSize,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Three pulsing dots shown while Celion is processing a response ────────────

class _VoiceThinkingDots extends StatefulWidget {
  const _VoiceThinkingDots();

  @override
  State<_VoiceThinkingDots> createState() => _VoiceThinkingDotsState();
}

class _VoiceThinkingDotsState extends State<_VoiceThinkingDots>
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
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Dot(controller: _controller, delay: 0.0),
        const SizedBox(width: 8),
        _Dot(controller: _controller, delay: 0.2),
        const SizedBox(width: 8),
        _Dot(controller: _controller, delay: 0.4),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  final AnimationController controller;
  final double delay;

  const _Dot({required this.controller, required this.delay});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) {
        final t = ((controller.value - delay) % 1.0 + 1.0) % 1.0;
        // Sine pulse: 0.25 (dim) → 1.0 (bright) → 0.25 (dim)
        final opacity = 0.25 + 0.75 * sin(t * pi);
        return Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF00E5FF).withValues(alpha: opacity),
          ),
        );
      },
    );
  }
}
