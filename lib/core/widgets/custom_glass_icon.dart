import 'package:flutter/material.dart';

/// Glass-like circular *ring* (transparent center). Icon is separate on top.
class GlassRingButton extends StatelessWidget {
  const GlassRingButton({
    super.key,
    this.size = 160,
    required this.icon,
    this.onTap,
    this.iconSize,
    this.iconColor = Colors.white,
    this.tint = const Color(0xFFB8AEFF), // subtle lilac you can tweak
    this.ringOpacity = 0.22,             // base ring opacity
  });

  final double size;
  final IconData icon;
  final VoidCallback? onTap;
  final double? iconSize;
  final Color iconColor;

  /// Tint mixed into the ring (matches your reference).
  final Color tint;

  /// Overall opacity for the base ring (0.15–0.3 usually looks right).
  final double ringOpacity;

  @override
  Widget build(BuildContext context) {
    final iconPx = iconSize ?? size * .32;

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size.square(size),
              painter: _GlassRingPainter(
                tint: tint,
                ringOpacity: ringOpacity,
              ),
            ),
            Icon(icon, color: iconColor, size: iconPx),
          ],
        ),
      ),
    );
  }
}

class _GlassRingPainter extends CustomPainter {
  _GlassRingPainter({
    required this.tint,
    required this.ringOpacity,
  });

  final Color tint;
  final double ringOpacity;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final ringW = r * 0.085;        // ring thickness
    final R = r * 0.88;             // ring radius (center of stroke)

    // ---------- 0) Soft outer halo (lift from bg) ----------
    final halo = Paint()
      ..isAntiAlias = true
      ..color = Colors.white.withOpacity(0.16)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20);
    canvas.drawCircle(c, R * 1.02, halo);

    // ---------- 1) Uniform base ring (no seam) ----------
    final baseRing = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeWidth = ringW
      ..strokeCap = StrokeCap.round
      ..color = Color.lerp(Colors.white, tint, 0.4)!.withOpacity(ringOpacity);
    canvas.drawCircle(c, R, baseRing);

    // ---------- 2) Outer-edge brightness (glass thickness) ----------
    // A slightly bigger, very subtle ring brightens the *outer* edge.
    final outerEdge = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeWidth = ringW * 0.55
      ..color = Colors.white.withOpacity(0.10);
    canvas.drawCircle(c, R + ringW * 0.20, outerEdge);

    // ---------- 3) Inner micro-rim (crisp inner edge) ----------
    final innerRim = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeWidth = ringW * 0.22
      ..color = Colors.white.withOpacity(0.10);
    canvas.drawCircle(c, R - ringW * 0.35, innerRim);

    // ---------- 4) Top-left specular highlight (thick & blurred) ----------
    final arcRect = Rect.fromCircle(center: c, radius: R + ringW * 0.02);
    final highlight = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = ringW * 0.95
      ..color = Colors.white.withOpacity(0.80)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    // Span across the top-left quadrant (looks like your reference)
    canvas.drawArc(arcRect, -2.55, 1.90, false, highlight);

    // ---------- 5) Bottom-right faint sheen (very subtle) ----------
    final sheen = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = ringW * 0.85
      ..color = Color.lerp(Colors.white, tint, 0.6)!.withOpacity(0.28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    // Shorter arc near bottom-right
    canvas.drawArc(arcRect, 0.35, 1.05, false, sheen);

    // ---------- 6) Tiny inner shadow (very light, adds depth) ----------
    final innerShadow = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeWidth = ringW * 0.60
      ..color = Colors.black.withOpacity(0.10);
    canvas.drawCircle(c, R - ringW * 0.10, innerShadow);
  }

  @override
  bool shouldRepaint(covariant _GlassRingPainter old) =>
      old.tint != tint || old.ringOpacity != ringOpacity;
}
