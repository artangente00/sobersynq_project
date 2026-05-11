import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:sober_synq/core/widgets/custom_background.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart';
import '../../../../routes/app_routes.dart';
import '../../../quote_of_day/presentation/widgets/quote_of_day_card.dart';
import '../controllers/home_controller.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  // ✅ REDUCED HEIGHTS for more compact cards
  static const double _sobrietyCardH = 236;
  static const double _dailyCardH = 175;

  // ✅ NEW: consistent spacing between cards
  static const double _cardGap = 12; // try 10–14 if you want

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final HomeController controller;

  @override
  void initState() {
    super.initState();

    controller = Get.isRegistered<HomeController>()
        ? Get.find<HomeController>()
        : Get.put(HomeController(), permanent: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomBackground(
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

                          _buildMeditationCard(controller),
                          SizedBox(height: UiScale.s(HomePage._cardGap)),

                          _buildChallengesCard(controller),
                          SizedBox(height: UiScale.s(HomePage._cardGap)),

                          _buildGlassFeatureCard(
                            height: HomePage._dailyCardH,
                            iconAsset: 'assets/images/12_Steps.svg',
                            fallbackIcon: Icons.school,
                            title: 'Scholarship Credits',
                            description:
                                'Watch sponsor videos, answer quick questions, and earn time-based credits. Daily limit applies.',
                            buttonText: 'Earn Credits',
                            onTap: () => Get.toNamed(AppRoutes.scholarshipHome),
                          ),
                          SizedBox(height: UiScale.s(HomePage._cardGap)),

                          // ✨ 10 Steps Reflection Evening Card
                          _buildGlassFeatureCard(
                            height: HomePage._dailyCardH,
                            iconAsset: 'assets/images/10_steps.svg',
                            fallbackIcon: Icons.nightlight_round,
                            title: '10 Steps reflection evening',
                            description:
                                'Pause at the end of the day to check in with yourself. Reflect on your actions, emotions, and intentions. Celebrate progress, identify amends, and reset your spiritual footing for tomorrow.',
                            buttonText: 'Reflect Now',
                            onTap: () =>
                                Get.toNamed(AppRoutes.eveningReflection),
                          ),
                          SizedBox(height: UiScale.s(HomePage._cardGap)),

                          _buildGlassFeatureCard(
                            height: HomePage._dailyCardH,
                            iconAsset: 'assets/images/12_Steps.svg',
                            fallbackIcon: Icons.route,
                            title: '12 Steps Alchemy',
                            description:
                                '12-Step Alchemy blends recovery principles with reflection and clarity, helping you transform challenges into growth and live aligned daily.',
                            buttonText: 'Start Transformation',
                            onTap: () =>
                                Get.toNamed(AppRoutes.twelveStepAlchemy),
                          ),

                          SizedBox(height: UiScale.s(HomePage._cardGap)),

                          _buildGlassFeatureCard(
                            height: HomePage._dailyCardH,
                            iconAsset: 'assets/images/Sos1.svg',
                            fallbackIcon: Icons.warning_amber_rounded,
                            title: 'Emergency Support',
                            description:
                                'One tap delivers calming support, sends an alert with your message and location to your contacts, and keeps you grounded with soothing cues while help is on the way.',
                            buttonText: 'I Need Support',
                            onTap: () =>
                                controller.onQuickAccessTap('emergency'),
                          ),
                          SizedBox(height: UiScale.s(14)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              // 🎉 Monthly Confetti + 🎈 Yearly Balloons (Overlay)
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

  // ───────────────────────────── Cards ─────────────────────────────

  Widget _buildSobrietyJourneyCard(
    BuildContext context,
    HomeController controller,
  ) {
    final countdown = controller.countdownController;

    if (countdown == null) {
      return _GlassArcCard(
        height: UiScale.s(HomePage._sobrietyCardH),
        bottomLineInset: UiScale.s(10),
        child: const _SobrietyJourneyLayout(
          title: 'Sobriety Journey',
          sobrietyDate: null,
          totalDays: 0,
          years: 0,
          days: 0,
          hours: 0,
          minutes: 0,
          onTapRing: null,
        ),
        onTap: () => Get.toNamed(AppRoutes.countdown),
      );
    }

    return Obx(() {
      final hasDate = countdown.hasSobrietyDate.value;
      final sobrietyDate = countdown.sobrietyStartDate;

      return _GlassArcCard(
        height: UiScale.s(HomePage._sobrietyCardH),
        bottomLineInset: UiScale.s(10),
        onTap: () => Get.toNamed(AppRoutes.countdown),
        child: _SobrietyJourneyLayout(
          title: 'Sobriety Journey',
          sobrietyDate: hasDate ? sobrietyDate : null,
          totalDays: hasDate ? countdown.totalDays.value : 0,
          years: hasDate ? countdown.years.value : 0,
          days: hasDate ? (countdown.totalDays.value % 365) : 0,
          hours: hasDate ? countdown.hours.value : 0,
          minutes: hasDate ? countdown.minutes.value : 0,
          onTapRing: () => Get.toNamed(AppRoutes.countdown),
        ),
      );
    });
  }

  Widget _buildMeditationCard(HomeController controller) {
    return _GlassArcCard(
      height: UiScale.s(HomePage._dailyCardH),
      bottomLineInset: UiScale.s(10),
      onTap: () => Get.toNamed(AppRoutes.dailyMeditation),
      child: _FeatureWideLayout(
        iconAsset: 'assets/images/DailyMeditation.svg',
        fallbackIcon: Icons.self_improvement,
        title: 'Daily Meditation',
        description:
            'Before the world gets loud, take a quiet pause. Center your thoughts, steady your emotions, and set your intention so you can show up grounded, clear, and ready for the day ahead.',
        buttonText: 'Step Into Stillness',
        onButtonTap: () => Get.toNamed(AppRoutes.dailyMeditation),
      ),
    );
  }

  Widget _buildChallengesCard(HomeController controller) {
    return _GlassArcCard(
      height: UiScale.s(HomePage._dailyCardH),
      bottomLineInset: UiScale.s(10),
      onTap: () => Get.toNamed(AppRoutes.dailyChallenges),
      child: _FeatureWideLayout(
        iconAsset: 'assets/images/DailyChallenge.svg',
        fallbackIcon: Icons.task_alt,
        title: 'Daily Challenges & Micro Habits',
        description:
            'Complete small, meaningful challenges and simple habits each day to build focus, resilience, and lasting positive change—step by step, day by day.',
        buttonText: 'Build Your Habits',
        onButtonTap: () => Get.toNamed(AppRoutes.dailyChallenges),
      ),
    );
  }

  Widget _buildGlassFeatureCard({
    required double height,
    required String iconAsset,
    required IconData fallbackIcon,
    required String title,
    required String description,
    required String buttonText,
    required VoidCallback onTap,
  }) {
    return _GlassArcCard(
      height: UiScale.s(height),
      bottomLineInset: UiScale.s(10),
      onTap: onTap,
      child: _FeatureWideLayout(
        iconAsset: iconAsset,
        fallbackIcon: fallbackIcon,
        title: title,
        description: description,
        buttonText: buttonText,
        onButtonTap: onTap,
      ),
    );
  }

  // ───────────────────────────────── HEADER / WELCOME ─────────────────────────────────

  Widget _buildHeader(HomeController controller) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: UiScale.s(20),
        vertical: UiScale.s(12),
      ),
      child: Row(
        children: [
          // ✅ Hamburger Menu Icon - Links to All Features Page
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
}

// ───────────────────────────── HEADER SVG BUTTON ─────────────────────────────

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
    this.badgeCount = 0,
    required this.padding,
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

// ───────────────────────────── UI BLOCKS ───────────────────────────

class _GlassArcCard extends StatelessWidget {
  final double height;
  final Widget child;
  final VoidCallback? onTap;
  final double bottomLineInset;

  const _GlassArcCard({
    required this.height,
    required this.child,
    this.onTap,
    this.bottomLineInset = 10,
  });

  @override
  Widget build(BuildContext context) {
    final radius = UiScale.s(18);

    final card = Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF0B1733).withOpacity(0.90),
            const Color(0xFF071023).withOpacity(0.90),
          ],
        ),
        border: Border.all(
          color: const Color(0xFF22D3EE).withOpacity(0.35),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.35),
            blurRadius: UiScale.s(14),
            offset: Offset(0, UiScale.s(6)),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.hardEdge,
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _ArcLinesPainter())),
            // ✅ slightly more padding helps avoid fractional clipping at bottom
            Padding(padding: EdgeInsets.all(UiScale.s(14)), child: child),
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

// ✅ UPDATED: Shows sobriety date and time instead of subtitle
class _SobrietyJourneyLayout extends StatelessWidget {
  final String title;
  final DateTime? sobrietyDate;
  final int totalDays;
  final int years;
  final int days;
  final int hours;
  final int minutes;
  final VoidCallback? onTapRing;

  const _SobrietyJourneyLayout({
    required this.title,
    required this.sobrietyDate,
    required this.totalDays,
    required this.years,
    required this.days,
    required this.hours,
    required this.minutes,
    this.onTapRing,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          title,
          style: AppTheme.headingMedium.copyWith(
            fontSize: UiScale.s(21),
            fontWeight: FontWeight.w800,
            color: Colors.white.withOpacity(0.96),
            height: 1.2,
          ),
        ),
        SizedBox(height: UiScale.s(10)),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: _TimePill(
                      value: sobrietyDate != null ? years.toString() : '--',
                      label: 'YEARS',
                      highlighted: true,
                    ),
                  ),
                  SizedBox(width: UiScale.s(8)),
                  Expanded(
                    child: _TimePill(
                      value: sobrietyDate != null ? days.toString() : '--',
                      label: 'DAYS',
                    ),
                  ),
                  SizedBox(width: UiScale.s(8)),
                  Expanded(
                    child: _TimePill(
                      value: sobrietyDate != null ? hours.toString() : '--',
                      label: 'HOURS',
                    ),
                  ),
                  SizedBox(width: UiScale.s(8)),
                  Expanded(
                    child: _TimePill(
                      value: sobrietyDate != null
                          ? minutes.toString().padLeft(2, '0')
                          : '--',
                      label: 'MINUTES',
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: UiScale.s(10)),
            _FlippingCoin(size: UiScale.s(112), totalDays: totalDays),
          ],
        ),
        SizedBox(height: UiScale.s(16)),
        Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: UiScale.s(8)),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                "You're doing amazing! Keep Strong",
                style: AppTheme.bodyMedium.copyWith(
                  fontSize: UiScale.s(24),
                  color: Colors.white.withOpacity(0.98),
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TimePill extends StatelessWidget {
  final String value;
  final String label;
  final bool highlighted;

  const _TimePill({
    required this.value,
    required this.label,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: UiScale.s(76),
          child: Container(
            padding: EdgeInsets.symmetric(vertical: UiScale.s(11)),
            decoration: BoxDecoration(
              color: highlighted
                  ? const Color(0xFF8B5CF6).withOpacity(0.22)
                  : const Color(0xFF0F1419),
              borderRadius: BorderRadius.circular(UiScale.s(12)),
              border: Border.all(
                color: highlighted
                    ? const Color(0xFF8B5CF6)
                    : Colors.white.withOpacity(0.12),
                width: highlighted ? 1.6 : 1,
              ),
            ),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: UiScale.s(24),
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: UiScale.s(6)),
        SizedBox(
          height: UiScale.s(14),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: UiScale.s(10),
                fontWeight: FontWeight.w700,
                color: Colors.white.withOpacity(0.72),
                letterSpacing: 0.2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ───────────────────── FLIPPING COIN WIDGET ─────────────────────

class _FlippingCoin extends StatefulWidget {
  final double size;
  final int totalDays;

  const _FlippingCoin({this.size = 80, required this.totalDays});

  @override
  State<_FlippingCoin> createState() => _FlippingCoinState();
}

class _FlippingCoinState extends State<_FlippingCoin>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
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
    final totalDays = widget.totalDays;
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
                ? 'assets/images/${coinPrefix}_${coinNumber}_Front.png'
                : 'assets/images/${coinPrefix}_${coinNumber}_Back.png';
          } else {
            imagePath = _isShowingFront
                ? 'assets/images/${coinPrefix}_${coinNumber}_Back.png'
                : 'assets/images/${coinPrefix}_${coinNumber}_Front.png';
          }
        } else {
          imagePath = _isShowingFront
              ? 'assets/images/${coinPrefix}_${coinNumber}_Front.png'
              : 'assets/images/${coinPrefix}_${coinNumber}_Back.png';
        }

        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001)
            ..rotateY(angle),
          child: Container(
            width: widget.size,
            height: widget.size,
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
                              size: widget.size * 0.3,
                              color: Colors.red,
                            ),
                            SizedBox(height: widget.size * 0.05),
                            Text(
                              coinPrefix == 'Year'
                                  ? 'Year $coinNumber'
                                  : coinPrefix == 'Month'
                                  ? 'Month $coinNumber'
                                  : 'Day $coinNumber',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: widget.size * 0.15,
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
  }
}

/// ✅ FIXED LAYOUT (NO CLIPPING)
/// - No Stack/Positioned for text/button
/// - Button is below the text in the normal layout flow
/// - Prevents fractional-pixel clipping inside ClipRRect
class _FeatureWideLayout extends StatelessWidget {
  final String? iconAsset;
  final IconData fallbackIcon;
  final String title;
  final String description;
  final String buttonText;
  final VoidCallback onButtonTap;

  const _FeatureWideLayout({
    required this.iconAsset,
    required this.fallbackIcon,
    required this.title,
    required this.description,
    required this.buttonText,
    required this.onButtonTap,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final isWide = c.maxWidth >= 520;
        final btnW = isWide
            ? (c.maxWidth * 0.32).clamp(140.0, 190.0)
            : (c.maxWidth * 0.52).clamp(150.0, 200.0);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _IconBadge(assetOrNull: iconAsset, fallbackIcon: fallbackIcon),
                SizedBox(width: UiScale.s(10)),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.headingMedium.copyWith(
                      fontSize: UiScale.s(15),
                      fontWeight: FontWeight.w700,
                      height: 1.15,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: UiScale.s(6)),

            // ✅ Flexible text block (won't get cut)
            Expanded(
              child: Text(
                description,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                softWrap: true,
                style: AppTheme.bodyMedium.copyWith(
                  fontSize: UiScale.s(11),
                  color: Colors.white.withOpacity(0.85),
                  height: 1.3,
                ),
              ),
            ),

            SizedBox(height: UiScale.s(10)),

            Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                width: btnW,
                child: _BigPillButton(label: buttonText, onTap: onButtonTap),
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

  const _BigPillButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: UiScale.s(14),
          vertical: UiScale.s(8),
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: const LinearGradient(
            colors: [Color(0xFF7C3AED), Color(0xFF22D3EE)],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.25),
              blurRadius: UiScale.s(10),
              offset: Offset(0, UiScale.s(4)),
            ),
          ],
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: UiScale.s(11),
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
  @override
  void paint(Canvas canvas, Size size) {
    final topArcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF22D3EE).withOpacity(0.22);

    final bottomArcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF22D3EE).withOpacity(0.16);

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

// ───────────────────────────── BALLOON OVERLAY ─────────────────────────────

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
