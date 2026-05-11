import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../countdown/presentation/controllers/countdown_controller.dart';

class SobrietyJourneyCard extends StatefulWidget {
  final DateTime currentSobrietyDate;
  final DateTime? originalSobrietyDate;
  final bool showWholeJourney;
  final String? badgeAsset;

  const SobrietyJourneyCard({
    super.key,
    required this.currentSobrietyDate,
    this.originalSobrietyDate,
    this.showWholeJourney = true,
    this.badgeAsset,
  });

  @override
  State<SobrietyJourneyCard> createState() => _SobrietyJourneyCardState();
}

class _SobrietyJourneyCardState extends State<SobrietyJourneyCard>
    with SingleTickerProviderStateMixin {
  late final Timer _timer;
  late final AnimationController _flipController;
  late final Animation<double> _flipAnimation;
  DateTime _now = DateTime.now();
  bool _isShowingFront = true;
  bool _isFlipping = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (!mounted) return;
      setState(() => _now = DateTime.now());
    });

    _flipController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _flipAnimation = Tween<double>(begin: 0, end: 3.141592653589793).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOut),
    );

    _flipController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() {
          _isShowingFront = !_isShowingFront;
          _isFlipping = false;
        });
      }
    });

    _startFlipCycle();
  }

  @override
  void dispose() {
    _timer.cancel();
    _flipController.dispose();
    super.dispose();
  }

  void _startFlipCycle() async {
    await Future<void>.delayed(const Duration(seconds: 3));

    while (mounted) {
      setState(() => _isFlipping = true);
      _flipController.reset();
      await _flipController.forward();
      await Future<void>.delayed(const Duration(seconds: 3));
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = _calculateDateParts(widget.currentSobrietyDate, _now);
    final wholeJourney = widget.originalSobrietyDate != null
        ? _calculateDateParts(widget.originalSobrietyDate!, _now)
        : null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final scale = (width / 760).clamp(0.5, 1.0);
        final hasBadge = widget.badgeAsset != null;

        final radius = BorderRadius.circular(30 * scale);
        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              width: 1.4 * scale,
              color: const Color(0xFF55E8FF).withOpacity(0.58),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF8A2CFF).withOpacity(0.24),
                blurRadius: 24 * scale,
                spreadRadius: 0.2,
              ),
              BoxShadow(
                color: const Color(0xFF00D9FF).withOpacity(0.20),
                blurRadius: 28 * scale,
                spreadRadius: 0.3,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.passthrough,
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    color: const Color(0xFF05081A),
                    child: IgnorePointer(
                      child: Image.asset(
                        'assets/images/Sobriety_background.png',
                        fit: BoxFit.cover,
                        alignment: Alignment.center,
                        errorBuilder: (_, __, ___) => Image.asset(
                          'assets/images/Sobriety_backgrouund.png',
                          fit: BoxFit.cover,
                          alignment: Alignment.center,
                          errorBuilder: (_, __, ___) => Image.asset(
                            'assets/images/HD_Background.jpg',
                            fit: BoxFit.cover,
                            alignment: Alignment.center,
                            color: const Color(0xCC05081A),
                            colorBlendMode: BlendMode.darken,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(30 * scale),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            const Color(0xFF05081A).withOpacity(0.18),
                            Colors.transparent,
                            const Color(0xFF05081A).withOpacity(0.22),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _GalaxyDustPainter(scale: scale),
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: _neonEdgeLine(scale: scale),
                ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: _neonEdgeLine(scale: scale),
                ),
                Positioned(
                  top: 84 * scale,
                  left: -54 * scale,
                  child: _glowCircle(
                    size: 220 * scale,
                    color: const Color(0xFFD03CFF).withOpacity(.08),
                  ),
                ),
                Positioned(
                  top: 86 * scale,
                  left: 252 * scale,
                  child: _glowCircle(
                    size: 224 * scale,
                    color: const Color(0xFF3BE6FF).withOpacity(.07),
                  ),
                ),
                Positioned(
                  top: 92 * scale,
                  left: 64 * scale,
                  child: _tinyStar(
                    size: 2.4 * scale,
                    color: const Color(0xFFFFC6FF),
                  ),
                ),
                Positioned(
                  top: 126 * scale,
                  left: 126 * scale,
                  child: _tinyStar(
                    size: 1.9 * scale,
                    color: const Color(0xFFE18CFF),
                  ),
                ),
                Positioned(
                  top: 104 * scale,
                  right: 142 * scale,
                  child: _tinyStar(
                    size: 2.2 * scale,
                    color: const Color(0xFF9FF8FF),
                  ),
                ),
                Positioned(
                  top: 156 * scale,
                  right: 104 * scale,
                  child: _tinyStar(
                    size: 1.8 * scale,
                    color: const Color(0xFFC7FFFF),
                  ),
                ),
                Positioned(
                  top: 208 * scale,
                  left: 228 * scale,
                  child: _tinyStar(
                    size: 1.6 * scale,
                    color: const Color(0xFFE6A8FF),
                  ),
                ),
                Positioned(
                  top: 228 * scale,
                  right: 196 * scale,
                  child: _tinyStar(
                    size: 1.5 * scale,
                    color: const Color(0xFF9BEFFF),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(14 * scale),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: 6 * scale),
                      Padding(
                        padding: EdgeInsets.only(left: 44 * scale),
                        child: Text(
                          'Sobriety Journey',
                          style: TextStyle(
                            fontSize: 42 * scale,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: -1.0 * scale,
                          ),
                        ),
                      ),
                      SizedBox(height: 2 * scale),
                      Padding(
                        padding: EdgeInsets.only(left: 44 * scale),
                        child: RichText(
                          text: TextSpan(
                            style: TextStyle(
                              fontSize: 14 * scale,
                              color: Colors.white.withOpacity(.72),
                              fontWeight: FontWeight.w500,
                            ),
                            children: [
                              const TextSpan(text: 'One day at a time '),
                              TextSpan(text: String.fromCharCode(0x2022)),
                              const TextSpan(text: ' '),
                              const TextSpan(
                                text: "You've got this!",
                                style: TextStyle(
                                  color: Color(0xFF57E7FF),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 12 * scale),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: hasBadge ? 62 : 100,
                            child: _mainClock(current, scale: scale),
                          ),
                          if (hasBadge) SizedBox(width: 16 * scale),
                          if (hasBadge)
                            Expanded(
                              flex: 38,
                              child: Align(
                                alignment: Alignment.topCenter,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: _badge(widget.badgeAsset!, scale: scale),
                                ),
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: 4 * scale),
                      Container(
                        height: 1.0 * scale,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              const Color(0xFF6B5BFF).withOpacity(.18),
                              const Color(0xFF00D9FF).withOpacity(.34),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                      if (widget.showWholeJourney && wholeJourney != null) ...[
                        SizedBox(height: 10 * scale),
                        GestureDetector(
                          onTap: () => _showWholeJourneyEditor(context),
                          child: _wholeJourneySection(wholeJourney, scale: scale),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showWholeJourneyEditor(BuildContext context) async {
    if (!Get.isRegistered<CountdownController>()) {
      return;
    }

    final countdown = Get.find<CountdownController>();

    if (!countdown.hasSobrietyDate.value) {
      return;
    }

    DateTime selectedDate = countdown.originalSobrietyDate ??
        countdown.sobrietyStartDate ??
        DateTime.now();
    TimeOfDay selectedTime = countdown.originalSobrietyDate != null
        ? TimeOfDay.fromDateTime(countdown.originalSobrietyDate!)
        : TimeOfDay.fromDateTime(countdown.sobrietyStartDate ?? DateTime.now());

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1A2332),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: 16 + MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: StatefulBuilder(
            builder: (sheetContext, setState) {
              final lastDate = countdown.sobrietyStartDate ?? DateTime.now();

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        color: Color(0xFFEFD669),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Edit Your Whole Journey',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(Icons.close, color: Colors.white70),
                      ),
                    ],
                  ),
                  Text(
                    'This sets the anchor for the "Your Whole Journey" totals.',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.6),
                      fontSize: 13,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),
                  _editorTile(
                    icon: Icons.calendar_month,
                    title:
                        '${selectedDate.month}/${selectedDate.day}/${selectedDate.year}',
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
                        context: sheetContext,
                        initialDate: DateTime(
                          earliestYear,
                          selectedDate.month,
                          safeDay,
                        ),
                        firstDate: firstDate,
                        lastDate: DateTime(
                          lastDate.year,
                          lastDate.month,
                          lastDate.day,
                        ),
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
                      if (picked != null) setState(() => selectedDate = picked);
                    },
                  ),
                  const SizedBox(height: 12),
                  _editorTile(
                    icon: Icons.access_time,
                    title: selectedTime.format(sheetContext),
                    subtitle: 'Tap to change time (optional)',
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: sheetContext,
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
                      if (picked != null) setState(() => selectedTime = picked);
                    },
                  ),
                  const SizedBox(height: 18),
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
                        final ok = await countdown.setOriginalSobrietyDate(
                          anchorDateTime,
                        );
                        if (ok && sheetContext.mounted) {
                          Navigator.of(sheetContext).pop();
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFEFD669),
                        foregroundColor: const Color(0xFF0B1220),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Update Whole Journey',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _editorTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.12)),
        ),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF8B5CF6)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.6),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.white.withOpacity(0.55)),
          ],
        ),
      ),
    );
  }

  Widget _mainClock(_DateParts current, {required double scale}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final domeHeight = (w * 0.74).clamp(120.0, 270.0);

        return Column(
          children: [
            Container(
              width: w,
              height: domeHeight,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(w),
                  topRight: Radius.circular(w),
                  bottomLeft: Radius.circular(2 * scale),
                  bottomRight: Radius.circular(2 * scale),
                ),
                color: Colors.transparent,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(w),
                  topRight: Radius.circular(w),
                  bottomLeft: Radius.circular(2 * scale),
                  bottomRight: Radius.circular(2 * scale),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(painter: _NeonArcPainter(scale: scale)),
                    Align(
                      alignment: const Alignment(0, -0.08),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${current.years}',
                            style: TextStyle(
                              fontSize: (domeHeight * 0.38).clamp(36.0, 88.0),
                              height: .9,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFFE8F3FF),
                            ),
                          ),
                          SizedBox(height: 0.5 * scale),
                          Text(
                            current.years == 1 ? 'YEAR' : 'YEARS',
                            style: TextStyle(
                              fontSize: (domeHeight * 0.12).clamp(12.0, 24.0),
                              letterSpacing: 2.8 * scale,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFFD8E8FF),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 0.4 * scale),
            Transform.translate(
              offset: Offset(0, -3.6 * scale),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  children: [
                    _bottomTimeBlock(
                      value: current.months.toString(),
                      label: current.months == 1 ? 'MONTH' : 'MONTHS',
                      accent: const Color(0xFFE5B7FF),
                      scale: scale,
                    ),
                    Container(
                      margin: EdgeInsets.symmetric(horizontal: 8 * scale),
                      width: 1,
                      height: 34 * scale,
                      color: Colors.white.withOpacity(.16),
                    ),
                    _bottomTimeBlock(
                      value: current.days.toString(),
                      label: current.days == 1 ? 'DAY' : 'DAYS',
                      accent: const Color(0xFFB6F7FF),
                      scale: scale,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _wholeJourneySection(
    _DateParts wholeJourney, {
    required double scale,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        18 * scale,
        10 * scale,
        18 * scale,
        10 * scale,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24 * scale),
        color: Colors.black.withOpacity(.18),
        border: Border.all(color: const Color(0xFF4D5BFF).withOpacity(.30)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00D9FF).withOpacity(.08),
            blurRadius: 18 * scale,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                size: 24 * scale,
                color: const Color(0xFFEFD669),
              ),
              SizedBox(width: 6 * scale),
              Text(
                'Your Whole Journey',
                style: TextStyle(
                  fontSize: 16 * scale,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF69F0FF),
                ),
              ),
            ],
          ),
          SizedBox(height: 6 * scale),
          Container(
            height: 1.1 * scale,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  const Color(0xFF6B5BFF).withOpacity(.20),
                  const Color(0xFF00D9FF).withOpacity(.38),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          SizedBox(height: 8 * scale),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                _journeyBigStat(
                  value: wholeJourney.years.toString(),
                  label: wholeJourney.years == 1 ? 'YEAR' : 'YEARS',
                  scale: scale,
                ),
                Text(
                  ' ${String.fromCharCode(0x2022)} ',
                  style: TextStyle(
                    color: Colors.white.withOpacity(.55),
                    fontSize: 32 * scale,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                _journeyBigStat(
                  value: wholeJourney.months.toString(),
                  label: wholeJourney.months == 1 ? 'MONTH' : 'MONTHS',
                  accentColor: const Color(0xFF6CF6FF),
                  scale: scale,
                ),
              ],
            ),
          ),
          SizedBox(height: 2 * scale),
          Text(
            'Every attempt counts.',
            style: TextStyle(
              color: Colors.white.withOpacity(.68),
              fontSize: 12 * scale,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _journeyBigStat({
    required String value,
    required String label,
    required double scale,
    Color accentColor = Colors.white,
  }) {
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: value,
            style: TextStyle(
              fontSize: 32 * scale,
              fontWeight: FontWeight.w700,
              color: accentColor,
            ),
          ),
          TextSpan(
            text: ' $label',
            style: TextStyle(
              fontSize: 16 * scale,
              fontWeight: FontWeight.w700,
              color: Colors.white.withOpacity(.95),
              letterSpacing: 1.1 * scale,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomTimeBlock({
    required String value,
    required String label,
    required Color accent,
    required double scale,
  }) {
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: value,
            style: TextStyle(
              fontSize: 48 * scale,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
          TextSpan(
            text: ' $label',
            style: TextStyle(
              fontSize: 14 * scale,
              fontWeight: FontWeight.w600,
              color: Colors.white.withOpacity(.92),
              letterSpacing: 1.1 * scale,
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(String asset, {required double scale}) {
    final size = (235 * scale).clamp(120.0, 235.0);
    final hasFlipAssets = asset.contains('_Front');
    final frontAsset = asset;
    final backAsset = hasFlipAssets
        ? asset.replaceFirst('_Front', '_Back')
        : asset;

    if (!hasFlipAssets) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFFD86A).withOpacity(.28),
              blurRadius: 24 * scale,
            ),
          ],
        ),
        child: Image.asset(
          frontAsset,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Image.asset(
            'assets/images/Month_1_Front.webp',
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF1C2038),
              ),
              child: const Icon(
                Icons.image_not_supported_outlined,
                color: Colors.white70,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFD86A).withOpacity(.28),
            blurRadius: 24 * scale,
          ),
        ],
      ),
      child: AnimatedBuilder(
        animation: _flipAnimation,
        builder: (context, child) {
          final angle = _isFlipping ? _flipAnimation.value : 0.0;
          final imagePath = _isFlipping
              ? (angle < 3.141592653589793 / 2
                  ? (_isShowingFront ? frontAsset : backAsset)
                  : (_isShowingFront ? backAsset : frontAsset))
              : (_isShowingFront ? frontAsset : backAsset);

          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(angle),
            child: ClipOval(
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..rotateY(
                    angle >= 3.141592653589793 / 2 ? 3.141592653589793 : 0,
                  ),
                child: Image.asset(
                  imagePath,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Image.asset(
                    frontAsset,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => Image.asset(
                      'assets/images/Month_1_Front.webp',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _glowCircle({required double size, required Color color}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: color, blurRadius: 70, spreadRadius: 22)],
      ),
    );
  }

  Widget _neonEdgeLine({required double scale}) {
    return Container(
      height: 1.2 * scale,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: LinearGradient(
          colors: [
            const Color(0xFFB939FF).withOpacity(.32),
            const Color(0xFF36E4FF).withOpacity(.84),
            const Color(0xFFB939FF).withOpacity(.32),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF3CDFFF).withOpacity(.30),
            blurRadius: 8 * scale,
            spreadRadius: 0.1,
          ),
          BoxShadow(
            color: const Color(0xFFB939FF).withOpacity(.12),
            blurRadius: 7 * scale,
            spreadRadius: 0.05,
          ),
        ],
      ),
    );
  }

  Widget _tinyStar({required double size, required Color color}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(.85),
            blurRadius: 5,
            spreadRadius: 0.2,
          ),
        ],
      ),
    );
  }
}

class _DateParts {
  final int years;
  final int months;
  final int days;
  final int daysOnlyTotal;

  const _DateParts({
    required this.years,
    required this.months,
    required this.days,
    required this.daysOnlyTotal,
  });
}

class _NeonArcPainter extends CustomPainter {
  final double scale;

  const _NeonArcPainter({required this.scale});

  @override
  void paint(Canvas canvas, Size size) {
    final baselineY = size.height * 0.82;
    final arcRect = Rect.fromCenter(
      center: Offset(size.width / 2, baselineY),
      width: size.width * 0.98,
      height: size.width * 0.98,
    );

    final shader = LinearGradient(
      colors: const [Color(0xFFFF6AF5), Color(0xFF56ECFF)],
    ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6 * scale
      ..shader = shader
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);

    final core = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, 1.8 * scale)
      ..shader = shader;

    canvas.drawArc(arcRect, math.pi, math.pi, false, glow);
    canvas.drawArc(arcRect, math.pi, math.pi, false, core);

    final linePaint = Paint()
      ..strokeWidth = math.max(0.8, 1.2 * scale)
      ..shader = shader
      ..color = const Color(0xFF72E9FF).withOpacity(.72);
    canvas.drawLine(
      Offset(0, baselineY),
      Offset(size.width, baselineY),
      linePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _NeonArcPainter oldDelegate) =>
      oldDelegate.scale != scale;
}

class _GalaxyDustPainter extends CustomPainter {
  final double scale;

  const _GalaxyDustPainter({required this.scale});

  @override
  void paint(Canvas canvas, Size size) {
    final nebulaRight = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF5BE8FF).withOpacity(.14),
          const Color(0xFF5BE8FF).withOpacity(.05),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.83, size.height * 0.30),
          radius: size.width * 0.42,
        ),
      );
    canvas.drawCircle(
      Offset(size.width * 0.83, size.height * 0.30),
      size.width * 0.42,
      nebulaRight,
    );

    final nebulaLeft = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFE35CFF).withOpacity(.10),
          const Color(0xFFE35CFF).withOpacity(.03),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.20, size.height * 0.34),
          radius: size.width * 0.34,
        ),
      );
    canvas.drawCircle(
      Offset(size.width * 0.20, size.height * 0.34),
      size.width * 0.34,
      nebulaLeft,
    );

    for (int i = 0; i < 210; i++) {
      final x = _rand(i * 13.17) * size.width;
      final y = _rand(i * 9.31 + 2.7) * size.height;
      final t = _rand(i * 5.77 + 1.3);

      final radius = (0.45 + t * 1.2) * scale;
      final alpha = (0.12 + t * 0.42).clamp(0.0, 1.0);
      final starColor = Color.lerp(
        const Color(0xFF9EEFFF),
        const Color(0xFFE0A9FF),
        _rand(i * 3.11),
      )!;

      final p = Paint()..color = starColor.withOpacity(alpha);
      canvas.drawCircle(Offset(x, y), radius, p);

      if (i % 16 == 0) {
        final glow = Paint()
          ..color = const Color(0xFFB8F5FF).withOpacity(0.22)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2.2 * scale);
        canvas.drawCircle(Offset(x, y), radius * 2.8, glow);
      }
    }
  }

  double _rand(double seed) {
    final s = math.sin(seed * 12.9898 + 78.233) * 43758.5453;
    return s - s.floorToDouble();
  }

  @override
  bool shouldRepaint(covariant _GalaxyDustPainter oldDelegate) =>
      oldDelegate.scale != scale;
}

_DateParts _calculateDateParts(DateTime from, DateTime to) {
  final start = DateTime(from.year, from.month, from.day);
  final end = DateTime(to.year, to.month, to.day);

  if (end.isBefore(start)) {
    return const _DateParts(years: 0, months: 0, days: 0, daysOnlyTotal: 0);
  }

  var years = end.year - start.year;
  var months = end.month - start.month;
  var days = end.day - start.day;

  if (days < 0) {
    final previousMonth = DateTime(end.year, end.month, 0);
    days += previousMonth.day;
    months--;
  }

  if (months < 0) {
    months += 12;
    years--;
  }

  final remainingDaysAfterYears = end
      .difference(DateTime(start.year + years, start.month, start.day))
      .inDays;

  return _DateParts(
    years: years,
    months: months,
    days: days,
    daysOnlyTotal: remainingDaysAfterYears,
  );
}
