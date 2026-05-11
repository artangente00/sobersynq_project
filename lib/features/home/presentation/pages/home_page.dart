import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart';
import '../../../../core/widgets/custom_background.dart';
import '../../../../routes/app_routes.dart';
import '../widgets/sobriety_journey_card.dart';
import '../../../quote_of_day/presentation/widgets/quote_of_day_card.dart';
import '../controllers/home_controller.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  // Reduced heights for more compact cards
  static const double _dailyCardH = 164;

  // Consistent spacing between cards
  static const double _cardGap = 8;

  @override
  State<HomePage> createState() => _HomePageState();
}

enum _CardAccent { cool, warm, emergency }

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  late final HomeController controller;
  AnimationController? _warningPulseController;
  Animation<double>? _warningPulse;
  AnimationController? _bannerShimmerController;
  Animation<double>? _bannerShimmer;

  String _milestoneCoinAssetFromTotalDays(int totalDays) {
    if (totalDays >= 365) {
      final years = (totalDays / 365).floor().clamp(1, 30);
      return 'assets/images/Year_${years}_Front.webp';
    }

    if (totalDays >= 30) {
      final months = (totalDays / 30).floor().clamp(1, 18);
      return 'assets/images/Month_${months}_Front.webp';
    }

    final days = totalDays.clamp(0, 29);
    return 'assets/images/Day_${days}_Front.webp';
  }

  @override
  void initState() {
    super.initState();

    controller = Get.isRegistered<HomeController>()
        ? Get.find<HomeController>()
        : Get.put(HomeController(), permanent: true);

    _warningPulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _warningPulse = CurvedAnimation(
      parent: _warningPulseController!,
      curve: Curves.easeInOutCubic,
    );

    _bannerShimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat();
    _bannerShimmer = Tween<double>(begin: -0.35, end: 1.35).animate(
      CurvedAnimation(parent: _bannerShimmerController!, curve: Curves.linear),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.countdownController?.enableMilestoneNotifications();
    });
  }

  @override
  void dispose() {
    _warningPulseController?.dispose();
    _bannerShimmerController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: _HomeCosmicBackground(
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  _buildHeader(controller),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(horizontal: UiScale.s(20)),
                      child: Column(
                        children: [
                          SizedBox(height: UiScale.s(12)),
                          _buildWelcomeMessage(controller),
                          SizedBox(height: UiScale.s(14)),

                          _buildSobrietyJourneyCard(context, controller),
                          SizedBox(height: UiScale.s(HomePage._cardGap)),

                          const QuoteOfDayCard(height: 220),
                          SizedBox(height: UiScale.s(HomePage._cardGap)),

                          _buildMeditationCard(context, controller),
                          SizedBox(height: UiScale.s(HomePage._cardGap)),

                          _buildChallengesCard(controller),
                          SizedBox(height: UiScale.s(HomePage._cardGap)),

                          // 10 Step Evening Reflection Card
                          _buildCosmicFeatureCard(
                            height: HomePage._dailyCardH,
                            iconAsset: 'assets/icons/10 Step Evening.png',
                            fallbackIcon: Icons.nightlight_round,
                            title: '10 Step Evening Reflection',
                            description:
                                'Pause at the end of the day to check in with yourself. Reflect on your actions, emotions, and intentions. Celebrate progress, identify amends, and reset your\nspiritual footing for tomorrow.',
                            buttonText: 'Reflect Now',
                            onTap: () =>
                                Get.toNamed(AppRoutes.eveningReflection),
                            artAsset:
                                'assets/icons/Home/10 step evening reflection.png',
                          ),
                          SizedBox(height: UiScale.s(HomePage._cardGap)),

                          _buildCosmicFeatureCard(
                            height: HomePage._dailyCardH,
                            iconAsset: 'assets/icons/12 Step.png',
                            fallbackIcon: Icons.route,
                            title: '12 Steps Alchemy',
                            description:
                                '12-Step Alchemy blends recovery principles with reflection and clarity, helping you transform challenges into growth and live aligned daily.',
                            buttonText: 'Start Transformation',
                            onTap: () =>
                                Get.toNamed(AppRoutes.twelveStepAlchemy),
                            artAsset: 'assets/icons/Home/12 Step.png',
                          ),

                          SizedBox(height: UiScale.s(HomePage._cardGap)),

                          _buildCosmicFeatureCard(
                            height: HomePage._dailyCardH,
                            iconAsset: 'assets/icons/Emergency.png',
                            fallbackIcon: Icons.warning_amber_rounded,
                            title: 'Emergency Support',
                            description:
                                'One tap delivers calming support, sends an alert with your message and location to your contacts, and keeps you grounded with soothing cues while help is on the way.',
                            buttonText: 'I Need Support',
                            onTap: () => Get.toNamed(AppRoutes.emergency),
                            artAsset: 'assets/icons/Home/Emergency.png',
                            emergencyAccent: true,
                          ),

                          SizedBox(height: UiScale.s(90)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              // Monthly Confetti + Yearly Balloons (Overlay)
              Obx(() {
                final type = controller.celebrationType.value;

                if (type == CelebrationType.month) {
                  return Positioned.fill(
                    child: IgnorePointer(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConfettiWidget(
                          confettiController: controller.monthConfetti,
                          blastDirectionality: BlastDirectionality.explosive,
                          shouldLoop: false,
                          emissionFrequency: 0.06,
                          numberOfParticles: 22,
                          gravity: 0.25,
                          maxBlastForce: 18,
                          minBlastForce: 8,
                        ),
                      ),
                    ),
                  );
                }

                if (type == CelebrationType.year) {
                  return Positioned.fill(
                    child: IgnorePointer(
                      child: BalloonBurstOverlay(
                        key: ValueKey(controller.celebrationId.value),
                      ),
                    ),
                  );
                }

                return const SizedBox.shrink();
              }),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════ Cards ═══════════════════════════════════════════════════

  Widget _buildSobrietyJourneyCard(
    BuildContext context,
    HomeController controller,
  ) {
    final countdown = controller.countdownController;

    if (countdown == null) {
      return GestureDetector(
        onTap: () => Get.toNamed(AppRoutes.countdown),
        child: SobrietyJourneyCard(
          currentSobrietyDate: DateTime.now(),
          originalSobrietyDate: DateTime.now(),
          showWholeJourney: true,
          badgeAsset: _milestoneCoinAssetFromTotalDays(0),
        ),
      );
    }

    return Obx(() {
      final hasDate = countdown.hasSobrietyDate.value;
      final sobrietyDate = countdown.sobrietyStartDate;
      final showWholeJourney = countdown.showWholeJourney.value;
      final totalDays = hasDate ? countdown.totalDays.value : 0;
      final original = countdown.originalSobrietyDateRx.value;
      final badgeAsset = _milestoneCoinAssetFromTotalDays(totalDays);

      return GestureDetector(
        onTap: () => Get.toNamed(AppRoutes.countdown),
        child: SobrietyJourneyCard(
          currentSobrietyDate: hasDate && sobrietyDate != null
              ? sobrietyDate
              : DateTime.now(),
          originalSobrietyDate: original,
          showWholeJourney: showWholeJourney,
          badgeAsset: badgeAsset,
        ),
      );
    });
  }

  Widget _buildMeditationCard(BuildContext context, HomeController controller) {
    return _buildCosmicFeatureCard(
      height: HomePage._dailyCardH,
      iconAsset: 'assets/icons/Daily Meditation.png',
      fallbackIcon: Icons.self_improvement,
      title: 'Daily Meditation',
      description:
          'Before the world gets loud, take a quiet pause. Center your thoughts, steady your emotions, and set your intention so you can show up grounded, clear, and ready for the day ahead.',
      buttonText: 'Step Into Stillness',
      onTap: () => Get.toNamed(AppRoutes.dailyMeditation),
      artAsset: 'assets/icons/Home/file_00000000fd7871fa82db2a00911a4507.png',
    );
  }

  Widget _buildChallengesCard(HomeController controller) {
    return _buildCosmicFeatureCard(
      height: HomePage._dailyCardH,
      iconAsset: 'assets/icons/Daily Challenges.png',
      fallbackIcon: Icons.task_alt,
      title: 'Daily Challenges & Micro Habits',
      description:
          'Complete small, meaningful challenges and simple habits each day to build focus, resilience, and lasting positive change—step by step, day by day.',
      buttonText: 'Build Your Habits',
      onTap: () => Get.toNamed(AppRoutes.dailyChallenges),
      artAsset: 'assets/icons/Home/Daily Challenges.png',
    );
  }

  Widget _buildCosmicFeatureCard({
    required double height,
    required String iconAsset,
    required IconData fallbackIcon,
    required String title,
    required String description,
    required String buttonText,
    required VoidCallback onTap,
    required String artAsset,
    bool warmAccent = false,
    bool emergencyAccent = false,
  }) {
    final accent = emergencyAccent
        ? _CardAccent.emergency
        : (warmAccent ? _CardAccent.warm : _CardAccent.cool);

    return _GlassArcCard(
      height: UiScale.s(height),
      bottomLineInset: UiScale.s(10),
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      accent: accent,
      child: _CosmicFeatureLayout(
        iconAsset: iconAsset,
        fallbackIcon: fallbackIcon,
        title: title,
        description: description,
        buttonText: buttonText,
        onButtonTap: onTap,
        artAsset: artAsset,
        warmAccent: warmAccent,
        emergencyAccent: emergencyAccent,
      ),
    );
  }

  // ═══════════════════════════════════════════════════ HEADER / WELCOME ═══════════════════════════════════════════════════

  Widget _buildHeader(HomeController controller) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: UiScale.s(20),
        vertical: UiScale.s(12),
      ),
      child: Row(
        children: [
          // Hamburger Menu Icon - Links to All Features Page
          InkWell(
            onTap: () => Get.toNamed(AppRoutes.allFeatures),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: EdgeInsets.all(UiScale.s(8)),
              child: Icon(
                Icons.menu,
                color: const Color(0xFF00E5FF),
                size: UiScale.s(28),
              ),
            ),
          ),

          SizedBox(width: UiScale.s(8)),

          const _BrandLogo(),
          const Spacer(),

          Obx(() {
            final bellCount = controller.notificationCount.value;
            final dmCount = controller.unreadDirectMessages;
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _HeaderSvgIconButton(
                  asset: 'assets/images/Bell.svg',
                  size: UiScale.s(42),
                  padding: EdgeInsets.symmetric(
                    horizontal: 0,
                    vertical: UiScale.s(4),
                  ),
                  badgeCount: bellCount,
                  onTap: controller.onNotificationsTap,
                ),
                _HeaderSvgIconButton(
                  asset: 'assets/images/Message.svg',
                  size: UiScale.s(42),
                  padding: EdgeInsets.symmetric(
                    horizontal: 0,
                    vertical: UiScale.s(4),
                  ),
                  badgeCount: dmCount,
                  onTap: () => Get.toNamed(AppRoutes.dmInbox),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildWelcomeMessage(HomeController controller) {
    return Obx(() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            'Welcome to SOBERSYNQ, ${controller.userName.value}',
            style: AppTheme.headingLarge.copyWith(
              fontSize: UiScale.s(24),
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: UiScale.s(4)),
          Text(
            'Your transformation continues today',
            style: AppTheme.bodyMedium.copyWith(
              fontSize: UiScale.s(14),
              color: AppTheme.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      );
    });
  }

  Widget _buildSneakPeekBanner() {
    final radius = BorderRadius.circular(UiScale.s(14));
    final pulse = _warningPulse ?? const AlwaysStoppedAnimation<double>(0.0);
    final shimmer =
        _bannerShimmer ?? const AlwaysStoppedAnimation<double>(-0.35);
    final merged = Listenable.merge([pulse, shimmer]);

    return AnimatedBuilder(
      animation: merged,
      builder: (context, child) {
        final t = pulse.value;
        final shimmerT = shimmer.value;
        final glowColor = Color.lerp(
          const Color(0x4DFFE36D),
          const Color(0xB3FFD633),
          t,
        )!;
        final leftBg = Color.lerp(
          const Color(0xFFFCF39B),
          const Color(0xFFFFEB70),
          t,
        )!;

        return LayoutBuilder(
          builder: (context, constraints) {
            final shimmerWidth = UiScale.s(86);
            final sweepX = (constraints.maxWidth * shimmerT) - shimmerWidth;

            return Container(
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Color(0xFFEAE37D), Color(0xFF79C4FF)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0x3348B9FF),
                    blurRadius: UiScale.s(20),
                    offset: Offset(0, UiScale.s(8)),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: radius,
                child: Stack(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: UiScale.s(62),
                          height: UiScale.s(58),
                          decoration: BoxDecoration(
                            color: leftBg,
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(UiScale.s(14)),
                              bottomLeft: Radius.circular(UiScale.s(14)),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: glowColor,
                                blurRadius: UiScale.s(20 + (12 * t)),
                                spreadRadius: UiScale.s(0.3 + (0.8 * t)),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Image.asset(
                              'assets/icons/siren.png',
                              width: UiScale.s(34),
                              height: UiScale.s(34),
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) =>
                                  _BlueSirenIcon(size: UiScale.s(34)),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: UiScale.s(10),
                              vertical: UiScale.s(9),
                            ),
                            child: RichText(
                              text: TextSpan(
                                style: AppTheme.bodyMedium.copyWith(
                                  fontSize: UiScale.s(12.5),
                                  color: const Color(0xFF0F2235),
                                  height: 1.24,
                                ),
                                children: const [
                                  TextSpan(
                                    text: 'Sneak Peek:',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  TextSpan(
                                    text:
                                        ' SOBERSYNQ is currently in exclusive beta preview.',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Stack(
                          children: [
                            Positioned(
                              left: sweepX,
                              top: -UiScale.s(18),
                              child: Transform.rotate(
                                angle: -0.24,
                                child: Container(
                                  width: shimmerWidth,
                                  height: UiScale.s(104),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                      colors: [
                                        Colors.white.withValues(alpha: 0.0),
                                        Colors.white.withValues(alpha: 0.18),
                                        Colors.white.withValues(alpha: 0.0),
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
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _HomeCosmicBackground extends StatelessWidget {
  final Widget child;

  const _HomeCosmicBackground({required this.child});

  @override
  Widget build(BuildContext context) {
    return CustomBackground(child: child);
  }
}

class _BlueSirenIcon extends StatelessWidget {
  final double size;

  const _BlueSirenIcon({required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            width: size * 1.25,
            height: size * 1.25,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  Color(0x9937D7FF),
                  Color(0x5537D7FF),
                  Color(0x0037D7FF),
                ],
              ),
            ),
          ),
          for (final angle in const [-1.0, -0.45, 0.0, 0.45, 1.0])
            Transform.translate(
              offset: Offset(0, -size * 0.48),
              child: Transform.rotate(
                angle: angle,
                child: Container(
                  width: size * 0.22,
                  height: size * 0.06,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(size * 0.06),
                  ),
                ),
              ),
            ),
          Positioned(
            bottom: size * 0.02,
            child: Container(
              width: size * 0.72,
              height: size * 0.2,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(size * 0.18),
                gradient: const LinearGradient(
                  colors: [Color(0xFF0B3FBF), Color(0xFF1C7CFF)],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: size * 0.17,
            child: Container(
              width: size * 0.58,
              height: size * 0.48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(size * 0.26),
                  topRight: Radius.circular(size * 0.26),
                  bottomLeft: Radius.circular(size * 0.08),
                  bottomRight: Radius.circular(size * 0.08),
                ),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF32E3FF),
                    Color(0xFF1A7BE8),
                    Color(0xFF0A3AA8),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: size * 0.42,
            child: Container(
              width: size * 0.16,
              height: size * 0.28,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(size * 0.12),
                color: Colors.white.withValues(alpha: 0.82),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderSvgIconButton extends StatelessWidget {
  final String asset;
  final double size;
  final EdgeInsets padding;
  final VoidCallback onTap;
  final int badgeCount;

  const _HeaderSvgIconButton({
    required this.asset,
    required this.size,
    required this.onTap,
    required this.padding,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    const iconColor = Color(0xFF00E5FF);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Padding(
        padding: padding,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            SvgPicture.asset(
              asset,
              width: size,
              height: size,
              fit: BoxFit.contain,
              colorFilter: const ColorFilter.mode(iconColor, BlendMode.srcIn),
              placeholderBuilder: (_) => SizedBox(
                width: size,
                height: size,
                child: Center(
                  child: SizedBox(
                    width: UiScale.s(14),
                    height: UiScale.s(14),
                    child: const CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
            ),
            if (badgeCount > 0)
              Positioned(
                top: UiScale.s(-2),
                right: UiScale.s(-6),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: UiScale.s(7),
                    vertical: UiScale.s(2),
                  ),
                  decoration: BoxDecoration(
                    color: Colors.redAccent,
                    borderRadius: BorderRadius.circular(UiScale.s(12)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.redAccent.withOpacity(0.4),
                        blurRadius: UiScale.s(8),
                        offset: Offset(0, UiScale.s(2)),
                      ),
                    ],
                  ),
                  constraints: BoxConstraints(minWidth: UiScale.s(20)),
                  child: Text(
                    badgeCount > 99 ? '99+' : badgeCount.toString(),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: UiScale.s(10),
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BrandLogo extends StatelessWidget {
  const _BrandLogo();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: UiScale.s(40),
      width: UiScale.s(160),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Image.asset(
          'assets/images/newlogo1.png',
          fit: BoxFit.contain,
          errorBuilder: (context, error, stack) {
            return Container(
              alignment: Alignment.centerLeft,
              padding: EdgeInsets.symmetric(horizontal: UiScale.s(6)),
              child: Text(
                'SOBERSYNQ',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: UiScale.s(18),
                  fontWeight: FontWeight.bold,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _GlassArcCard extends StatelessWidget {
  final double height;
  final Widget child;
  final VoidCallback? onTap;
  final double bottomLineInset;
  final EdgeInsets contentPadding;
  final _CardAccent accent;

  const _GlassArcCard({
    required this.height,
    required this.child,
    required this.accent,
    this.onTap,
    this.bottomLineInset = 10,
    this.contentPadding = const EdgeInsets.all(0),
  });

  @override
  Widget build(BuildContext context) {
    final radius = UiScale.s(18);
    final outlineColor = switch (accent) {
      _CardAccent.cool => const Color(0xFF69D4FF),
      _CardAccent.warm => const Color(0xFFE9C36B),
      _CardAccent.emergency => const Color(0xFFFF9170),
    };
    final innerGlowColor = switch (accent) {
      _CardAccent.cool => const Color(0xFF7E7BFF),
      _CardAccent.warm => const Color(0xFFFFE39A),
      _CardAccent.emergency => const Color(0xFFFFB08E),
    };
    final haloColor = switch (accent) {
      _CardAccent.cool => const Color(0xFF54CFFF),
      _CardAccent.warm => const Color(0xFFFFC86A),
      _CardAccent.emergency => const Color(0xFFFF8C75),
    };

    final card = Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF2A2146).withOpacity(0.95),
            const Color(0xFF1A1832).withOpacity(0.98),
          ],
        ),
        border: Border.all(color: outlineColor.withOpacity(0.88), width: 1.3),
        boxShadow: [
          BoxShadow(
            color: haloColor.withOpacity(0.20),
            blurRadius: UiScale.s(30),
            spreadRadius: UiScale.s(1.2),
            offset: Offset(0, UiScale.s(2)),
          ),
          BoxShadow(
            color: outlineColor.withOpacity(0.30),
            blurRadius: UiScale.s(24),
            spreadRadius: -UiScale.s(1.2),
            offset: Offset(0, UiScale.s(8)),
          ),
          BoxShadow(
            color: innerGlowColor.withOpacity(0.18),
            blurRadius: UiScale.s(18),
            spreadRadius: -UiScale.s(4.5),
            offset: Offset(0, UiScale.s(3)),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.35),
            blurRadius: UiScale.s(16),
            offset: Offset(0, UiScale.s(6)),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.hardEdge,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _ArcLinesPainter(accent)),
            ),
            Positioned(
              left: UiScale.s(1.2),
              right: UiScale.s(1.2),
              top: UiScale.s(1.2),
              child: IgnorePointer(
                child: Container(
                  height: UiScale.s(28),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(radius),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withOpacity(0.12),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(radius),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.08),
                      width: UiScale.s(0.8),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: haloColor.withOpacity(0.16),
                        blurRadius: UiScale.s(18),
                        spreadRadius: -UiScale.s(4),
                        offset: Offset.zero,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (bottomLineInset > 0)
              Positioned(
                left: bottomLineInset,
                right: bottomLineInset,
                bottom: UiScale.s(8),
                child: Container(
                  height: 1,
                  color: Colors.white.withOpacity(0.08),
                ),
              ),
            Padding(padding: contentPadding, child: child),
          ],
        ),
      ),
    );

    if (onTap == null) return card;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(radius),
      child: card,
    );
  }
}

class _CosmicFeatureLayout extends StatelessWidget {
  final String iconAsset;
  final IconData fallbackIcon;
  final String title;
  final String description;
  final String buttonText;
  final VoidCallback onButtonTap;
  final String artAsset;
  final bool warmAccent;
  final bool emergencyAccent;

  const _CosmicFeatureLayout({
    required this.iconAsset,
    required this.fallbackIcon,
    required this.title,
    required this.description,
    required this.buttonText,
    required this.onButtonTap,
    required this.artAsset,
    this.warmAccent = false,
    this.emergencyAccent = false,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final textRightInset = (c.maxWidth * 0.30).clamp(96.0, 138.0);
        final buttonW = (c.maxWidth * 0.38).clamp(148.0, 190.0);
        final radius = BorderRadius.circular(UiScale.s(14));

        return Stack(
          children: [
            Positioned.fill(
              child: ClipRRect(
                borderRadius: radius,
                child: Opacity(
                  opacity: 0.96,
                  child: Image.asset(
                    artAsset,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x4D050A1E), Color(0x90050A1E)],
                  ),
                ),
              ),
            ),
            if (warmAccent || emergencyAccent)
              Positioned(
                right: UiScale.s(14),
                bottom: UiScale.s(34),
                child: IgnorePointer(
                  child: Container(
                    width: UiScale.s(108),
                    height: UiScale.s(108),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: emergencyAccent
                            ? const [
                                Color(0xCCFF7A8A),
                                Color(0x7AFF4861),
                                Color(0x00FF3E54),
                              ]
                            : const [
                                Color(0xCCFFDE88),
                                Color(0x8CFFBC53),
                                Color(0x00FFB44A),
                              ],
                        stops: const [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsets.all(UiScale.s(8)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _IconBadge(
                        assetOrNull: iconAsset,
                        fallbackIcon: fallbackIcon,
                      ),
                      SizedBox(width: UiScale.s(7)),
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 2,
                          style: AppTheme.headingMedium.copyWith(
                            fontSize: UiScale.s(14.2),
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: UiScale.s(2)),
                  Padding(
                    padding: EdgeInsets.only(right: UiScale.s(textRightInset)),
                    child: Text(
                      description,
                      maxLines: 5,
                      style: AppTheme.bodyMedium.copyWith(
                        fontSize: UiScale.s(10.6),
                        color: Colors.white.withOpacity(0.9),
                        height: 1.15,
                      ),
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
            Positioned(
              right: UiScale.s(12),
              bottom: UiScale.s(12),
              child: SizedBox(
                width: UiScale.s(buttonW),
                child: _BigPillButton(
                  label: buttonText,
                  onTap: onButtonTap,
                  goldVariant: warmAccent,
                  emergencyVariant: emergencyAccent,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BigPillButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool goldVariant;
  final bool emergencyVariant;

  const _BigPillButton({
    required this.label,
    required this.onTap,
    this.goldVariant = false,
    this.emergencyVariant = false,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(999);
    final borderColor = emergencyVariant
        ? const Color(0xD1FFC1C6)
        : goldVariant
        ? const Color(0xFFFFF4C8).withOpacity(0.78)
        : const Color(0xFFA7F3FF).withOpacity(0.78);
    final gradient = emergencyVariant
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFF6A73), Color(0xFFFF273D), Color(0xFFB90E20)],
          )
        : goldVariant
        ? const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF4CB), Color(0xFFF6D679), Color(0xFFD89430)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF915DFF), Color(0xFF5A63FF), Color(0xFF22CEFF)],
          );
    final textColor = goldVariant ? const Color(0xFF121212) : Colors.white;

    return InkWell(
      onTap: onTap,
      borderRadius: radius,
      child: Container(
        height: UiScale.s(34),
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: gradient,
          border: Border.all(color: borderColor, width: UiScale.s(1.0)),
          boxShadow: [
            BoxShadow(
              color: Colors.white.withOpacity(0.08),
              blurRadius: UiScale.s(5),
              spreadRadius: -UiScale.s(2.4),
              offset: Offset(0, -UiScale.s(1.2)),
            ),
            BoxShadow(
              color: Colors.white.withOpacity(0.06),
              blurRadius: UiScale.s(6),
              spreadRadius: -UiScale.s(2.5),
              offset: Offset(0, -UiScale.s(2.0)),
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.20),
              blurRadius: UiScale.s(8),
              spreadRadius: -UiScale.s(2.2),
              offset: Offset(0, UiScale.s(3.0)),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.white.withOpacity(0.16),
                Colors.white.withOpacity(0.08),
                Colors.transparent,
                Colors.black.withOpacity(0.05),
                Colors.black.withOpacity(0.12),
              ],
              stops: const [0.0, 0.28, 0.58, 0.82, 1.0],
            ),
            border: Border.all(
              color: Colors.white.withOpacity(0.05),
              width: UiScale.s(0.6),
            ),
          ),
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: UiScale.s(16)),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.w900,
                  fontSize: UiScale.s(10.3),
                  letterSpacing: 0.1,
                  shadows: [
                    Shadow(
                      color: Colors.white.withOpacity(
                        goldVariant ? 0.10 : 0.09,
                      ),
                      offset: Offset(0, -UiScale.s(0.5)),
                      blurRadius: UiScale.s(1.0),
                    ),
                    Shadow(
                      color: Colors.black.withOpacity(0.24),
                      offset: Offset(0, UiScale.s(1.2)),
                      blurRadius: UiScale.s(2.2),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  final String? assetOrNull;
  final IconData fallbackIcon;

  const _IconBadge({required this.assetOrNull, required this.fallbackIcon});

  static const Color _defaultSvgTint = Color(0xFF0CF7FE);
  static const Color _sosSvgTint = Color(0xFFFF0004);
  static const double _iconSize = 32;
  static const Set<String> _redSvgs = {'assets/images/Sos1.svg'};

  Color _tintFor(String assetPath) =>
      _redSvgs.contains(assetPath) ? _sosSvgTint : _defaultSvgTint;

  @override
  Widget build(BuildContext context) {
    final asset = assetOrNull?.trim() ?? '';
    final boxSize = UiScale.s(40);
    final iconSize = UiScale.s(_iconSize);

    if (asset.isEmpty) {
      return SizedBox(
        width: boxSize,
        height: boxSize,
        child: Center(
          child: Icon(
            fallbackIcon,
            color: Colors.white.withOpacity(0.95),
            size: iconSize,
          ),
        ),
      );
    }

    if (asset.toLowerCase().endsWith('.svg')) {
      final tint = _tintFor(asset);
      return SizedBox(
        width: boxSize,
        height: boxSize,
        child: Center(
          child: SvgPicture.asset(
            asset,
            width: iconSize,
            height: iconSize,
            fit: BoxFit.contain,
            colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
            placeholderBuilder: (_) => SizedBox(
              width: iconSize,
              height: iconSize,
              child: Center(
                child: SizedBox(
                  width: UiScale.s(12),
                  height: UiScale.s(12),
                  child: const CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: boxSize,
      height: boxSize,
      child: Center(
        child: Image.asset(
          asset,
          width: iconSize,
          height: iconSize,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Icon(
            fallbackIcon,
            color: Colors.white.withOpacity(0.95),
            size: iconSize,
          ),
        ),
      ),
    );
  }
}

class _ArcLinesPainter extends CustomPainter {
  final _CardAccent accent;
  const _ArcLinesPainter(this.accent);

  @override
  void paint(Canvas canvas, Size size) {
    final arcA = switch (accent) {
      _CardAccent.cool => const Color(0xFF57D9FF),
      _CardAccent.warm => const Color(0xFFE9A06D),
      _CardAccent.emergency => const Color(0xFFFF9A69),
    };
    final arcB = switch (accent) {
      _CardAccent.cool => const Color(0xFF7F7DFF),
      _CardAccent.warm => const Color(0xFFF6D577),
      _CardAccent.emergency => const Color(0xFFFF6E63),
    };

    final topArcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..color = arcA.withOpacity(0.2);

    final bottomArcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..color = arcB.withOpacity(0.16);

    final oval = Rect.fromCenter(
      center: Offset(size.width * 0.5, size.height * 0.5),
      width: size.width * 1.55,
      height: size.height * 1.25,
    );

    final topPath = Path()..addArc(oval, math.pi * 1.08, -math.pi * 1.16);
    final bottomPath = Path()..addArc(oval, math.pi * 0.92, math.pi * 1.16);

    canvas.drawPath(topPath, topArcPaint);
    canvas.drawPath(bottomPath, bottomArcPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ═══════════════════════════════════════════════════ BALLOON OVERLAY ═══════════════════════════════════════════════════

class BalloonBurstOverlay extends StatefulWidget {
  const BalloonBurstOverlay({super.key});

  @override
  State<BalloonBurstOverlay> createState() => _BalloonBurstOverlayState();
}

class _BalloonBurstOverlayState extends State<BalloonBurstOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _t;

  final _rand = math.Random();

  late final List<_Balloon> _balloons = List.generate(12, (_) {
    return _Balloon(
      x: _rand.nextDouble(),
      size: 36 + _rand.nextDouble() * 26,
      drift: (_rand.nextDouble() - 0.5) * 0.25,
      delay: _rand.nextDouble() * 0.25,
    );
  });

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    );
    _t = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _t,
      builder: (_, __) {
        final size = MediaQuery.of(context).size;

        return Stack(
          children: [
            for (final b in _balloons)
              _buildBalloon(size: size, b: b, t: _t.value),
          ],
        );
      },
    );
  }

  Widget _buildBalloon({
    required Size size,
    required _Balloon b,
    required double t,
  }) {
    final tt = ((t - b.delay) / (1 - b.delay)).clamp(0.0, 1.0);

    final startY = size.height * 0.95;
    final endY = -b.size * 1.6;
    final y = startY + (endY - startY) * tt;

    final x = (size.width * b.x) + (size.width * b.drift * tt);

    return Positioned(
      left: x,
      top: y,
      child: _BalloonWidget(size: b.size),
    );
  }
}

class _Balloon {
  final double x;
  final double size;
  final double drift;
  final double delay;

  _Balloon({
    required this.x,
    required this.size,
    required this.drift,
    required this.delay,
  });
}

class _BalloonWidget extends StatelessWidget {
  final double size;
  const _BalloonWidget({required this.size});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size * 1.35),
      painter: _BalloonPainter(),
    );
  }
}

class _BalloonPainter extends CustomPainter {
  final _rand = math.Random();

  @override
  void paint(Canvas canvas, Size size) {
    final color = Color.fromARGB(
      255,
      140 + _rand.nextInt(90),
      140 + _rand.nextInt(90),
      140 + _rand.nextInt(90),
    ).withOpacity(0.95);

    final paint = Paint()..color = color;

    final w = size.width;
    final h = size.height;

    final ovalRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.42),
      width: w * 0.85,
      height: h * 0.72,
    );
    canvas.drawOval(ovalRect, paint);

    final knot = Path()
      ..moveTo(w * 0.5, h * 0.78)
      ..lineTo(w * 0.44, h * 0.86)
      ..lineTo(w * 0.56, h * 0.86)
      ..close();
    canvas.drawPath(knot, Paint()..color = paint.color.withOpacity(0.9));

    final stringPaint = Paint()
      ..color = Colors.white.withOpacity(0.55)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;

    final p = Path()
      ..moveTo(w * 0.5, h * 0.86)
      ..cubicTo(w * 0.55, h * 0.95, w * 0.35, h * 1.05, w * 0.5, h * 1.18);

    canvas.drawPath(p, stringPaint);

    final highlight = Paint()..color = Colors.white.withOpacity(0.22);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.38, h * 0.33),
        width: w * 0.18,
        height: h * 0.22,
      ),
      highlight,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
