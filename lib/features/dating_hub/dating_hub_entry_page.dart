import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/screens/dating_waitlist_flow.dart';
import '../../core/theme/app_theme.dart';

class DatingHubEntryPage extends StatefulWidget {
  const DatingHubEntryPage({super.key});

  static const LinearGradient ctaGradient = LinearGradient(
    colors: [Color(0xFF6366F1), Color(0xFFEC4899)],
  );

  @override
  State<DatingHubEntryPage> createState() => _DatingHubEntryPageState();
}

class _DatingHubEntryPageState extends State<DatingHubEntryPage> {
  bool _hasSignedUp = false;

  @override
  void initState() {
    super.initState();
    _checkExistingSignup();
  }

  Future<void> _checkExistingSignup() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      return;
    }

    try {
      final directDoc = await FirebaseFirestore.instance
          .collection('dating_waitlist')
          .doc(userId)
          .get();

      if (directDoc.exists) {
        if (mounted) {
          setState(() {
            _hasSignedUp = true;
          });
        }
        return;
      }

      final waitlistQuery = await FirebaseFirestore.instance
          .collection('dating_waitlist')
          .where('userId', isEqualTo: userId)
          .limit(1)
          .get();

      if (waitlistQuery.docs.isNotEmpty && mounted) {
        setState(() {
          _hasSignedUp = true;
        });
      }
    } catch (_) {
      // Keep intro usable if the lookup fails.
    }
  }

  void _showAlreadySubmittedDialog() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1B1833),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Already Submitted',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        content: Text(
          'This account has already submitted the dating survey.',
          style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'OK',
              style: TextStyle(color: Color(0xFFB794F4)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/icons/dating/soberdating_background.png',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return const ColoredBox(color: Color(0xFF0B0B16));
            },
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF0B0B16).withValues(alpha: 0.15),
                  const Color(0xFF0B0B16).withValues(alpha: 0.35),
                  const Color(0xFF0B0B16).withValues(alpha: 0.55),
                ],
              ),
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.topCenter,
                radius: 0.9,
                colors: [Color(0x22000000), Color(0xAA0B0B16)],
                stops: [0.0, 1.0],
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0x663A1C77),
                  const Color(0x00000000),
                  const Color(0x662E1133),
                ],
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 32),
              child: Column(
                children: [
                  _GlassCard(
                    child: Column(
                      children: [
                        Image.asset(
                          'assets/icons/dating/sobersynq_dating_logo.png',
                          height: 52,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return const SizedBox(height: 52);
                          },
                        ),
                        const SizedBox(height: 8),
                        const _Pill(
                          text: 'SOBER DATING • REAL CONNECTIONS',
                          textColor: Color(0xFFB9B6FF),
                          background: Color(0xFF23203A),
                          borderColor: Color(0xFF2E2A4A),
                          fontSize: 11,
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Find your people.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            height: 1.1,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        const _GradientText(
                          'Stay sober.',
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          gradient: LinearGradient(
                            colors: [Color(0xFFA855F7), Color(0xFFEC4899)],
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Meaningful connections with people\nwho are on the same path as you.',
                          style: TextStyle(
                            color: Color(0xFFA1A1AA),
                            fontSize: 13,
                            height: 1.4,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        const Row(
                          children: [
                            Expanded(
                              child: _FeatureCard(
                                iconPath: 'assets/icons/dating/dating_icon.png',
                                title: 'Sober Dating',
                                body:
                                    'Connect with people in recovery looking for\nreal relationships.',
                                pillText: 'BUILT FOR SOBRIETY',
                                pillColor: Color(0xFFA78BFA),
                              ),
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: _FeatureCard(
                                iconPath: 'assets/icons/dating/raw_icon.png',
                                title: 'Raw Recovery',
                                body:
                                    'Authentic hookups.\nSober only. No games,\njust real connection.',
                                pillText: 'SOBER • HONEST • REAL',
                                pillColor: Color(0xFFF87171),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        const _LaunchCard(),
                        const SizedBox(height: 18),
                        if (_hasSignedUp) ...[
                          _AlreadySignedUpBanner(
                            onViewConfirmation: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const DatingWaitlistFlow(
                                    startAtConfirmation: true,
                                  ),
                                ),
                              );
                            },
                            onExit: () => Navigator.pop(context),
                          ),
                          const SizedBox(height: 18),
                        ],
                        _PrimaryCta(
                          label: 'Start your journey',
                          onTap: () {
                            if (_hasSignedUp) {
                              _showAlreadySubmittedDialog();
                              return;
                            }
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const DatingWaitlistFlow(),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          '? Verified members only. Safe. Private. Sober.',
                          style: TextStyle(
                            color: Color(0xFF9CA3AF),
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text(
                            'Maybe later',
                            style: TextStyle(color: Color(0xFF9CA3AF)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AlreadySignedUpBanner extends StatelessWidget {
  const _AlreadySignedUpBanner({
    required this.onViewConfirmation,
    required this.onExit,
  });

  final VoidCallback onViewConfirmation;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1B1833),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF9D7BFF), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "You're already on the waitlist.",
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'This account has already submitted the dating survey.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: onViewConfirmation,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6366F1),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'View Confirmation',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: onExit,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white.withValues(alpha: 0.8),
                    side: const BorderSide(color: Color(0xFF3A2F5C)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Back to Home',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GradientText extends StatelessWidget {
  const _GradientText(
    this.text, {
    required this.fontSize,
    required this.fontWeight,
    required this.gradient,
  });

  final String text;
  final double fontSize;
  final FontWeight fontWeight;
  final Gradient gradient;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => gradient.createShader(
        Rect.fromLTWH(0, 0, bounds.width, bounds.height),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white,
          fontSize: fontSize,
          fontWeight: fontWeight,
          height: 1.1,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.text,
    required this.textColor,
    this.background,
    this.borderColor,
    this.fontSize = 11,
    this.padding,
    this.letterSpacing,
  });

  final String text;
  final Color textColor;
  final Color? background;
  final Color? borderColor;
  final double fontSize;
  final EdgeInsets? padding;
  final double? letterSpacing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background ?? textColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          style: TextStyle(
            color: textColor,
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
            letterSpacing: letterSpacing,
          ),
          maxLines: 1,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class _GlassCard extends StatelessWidget {
  const _GlassCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: const Color(0xFF141321).withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFF2C2A3D)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 30,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.iconPath,
    required this.title,
    required this.body,
    required this.pillText,
    required this.pillColor,
  });

  final String iconPath;
  final String title;
  final String body;
  final String pillText;
  final Color pillColor;

  @override
  Widget build(BuildContext context) {
    final borderColor = pillColor == const Color(0xFFA78BFA)
        ? const Color(0xFF6B63FF)
        : const Color(0xFFB33A3A);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
      decoration: BoxDecoration(
        color: const Color(0xFF16162A),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor.withValues(alpha: 0.45)),
        boxShadow: [
          BoxShadow(
            color: pillColor.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            height: 44,
            width: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                iconPath,
                height: 44,
                width: 44,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(
                    Icons.image_not_supported,
                    color: Colors.white54,
                    size: 20,
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: const TextStyle(
              color: Color(0xFF9CA3AF),
              fontSize: 11.5,
              height: 1.35,
            ),
            textAlign: TextAlign.center,
            maxLines: 3,
          ),
          const SizedBox(height: 10),
          _Pill(
            text: pillText,
            textColor: pillColor,
            background: pillColor.withValues(alpha: 0.12),
            borderColor: borderColor.withValues(alpha: 0.75),
            fontSize: 9,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            letterSpacing: 0.35,
          ),
        ],
      ),
    );
  }
}

class _LaunchCard extends StatelessWidget {
  const _LaunchCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF12111F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2B2A40)),
      ),
      child: Row(
        children: [
          Container(
            height: 36,
            width: 36,
            decoration: BoxDecoration(
              color: const Color(0xFF231B2F),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Image.asset(
              'assets/icons/dating/location_icon.png',
              height: 36,
              width: 36,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return const Icon(
                  Icons.location_on,
                  color: Color(0xFFFB7185),
                  size: 18,
                );
              },
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Launching in your city soon',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Dating features unlock when 500 verified users\njoin in your city.',
                  style: TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 11,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const _Pill(
            text: '500 TO UNLOCK',
            textColor: Color(0xFFF87171),
            background: Color(0xFF22131A),
            borderColor: Color(0xFF3A1E26),
            fontSize: 10,
          ),
        ],
      ),
    );
  }
}

class _PrimaryCta extends StatelessWidget {
  const _PrimaryCta({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          gradient: DatingHubEntryPage.ctaGradient,
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6366F1).withValues(alpha: 0.35),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                height: 28,
                width: 28,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(999),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.arrow_forward,
                  color: Colors.white,
                  size: 16,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
