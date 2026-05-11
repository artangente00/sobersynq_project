import 'dart:ui' as ui;
import 'package:flutter/material.dart';
class GlassRing extends StatelessWidget {
  const GlassRing({
    super.key,
    this.size = 220,
    this.stroke = 12,
    this.child,
    this.clipChild = false,
  });

  /// Diameter of the ring
  final double size;

  /// Thickness of the rim
  final double stroke;

  /// Optional widget to show inside the ring
  final Widget? child;

  /// If true, clips [child] to a circular mask
  final bool clipChild;

  @override
  Widget build(BuildContext context) {
    final innerPad = stroke * 0.75; // keep child away from rim a bit
    final innerSize = size - innerPad * 2;

    Widget inner = SizedBox(
      width: innerSize,
      height: innerSize,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: child ?? const SizedBox.shrink(),
      ),
    );

    if (clipChild) {
      inner = ClipOval(child: inner);
    }

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _GlassRingPainter(stroke: stroke),
          ),
          if (child != null) inner,
        ],
      ),
    );
  }
}

class _GlassRingPainter extends CustomPainter {
  _GlassRingPainter({required this.stroke});
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * 0.5 - stroke * 0.8;
    final rect = Rect.fromCircle(center: c, radius: r);

    // 1) Outer subtle glow
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke * 0.9
      ..color = Colors.white.withOpacity(0.10)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawCircle(c, r, glow);

    // 2) Base glass rim (with faint purple)
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke
      ..shader = ui.Gradient.sweep(
        c,
        [
          const Color(0x77FFFFFF), // bright start (~11 o'clock)
          const Color(0x00FFFFFF),
          const Color(0x22000000), // gentle dark (~5 o'clock)
          const Color(0x220F0018), // faint purple (~7 o'clock)
          const Color(0x55FFFFFF), // back to bright
        ],
        const [0.00, 0.20, 0.55, 0.78, 0.98],
        TileMode.clamp,
        -0.35,
      );
    canvas.drawCircle(c, r, base);

    // 3) Top-left highlight (soft bed + sharp lip) using additive blend
    canvas.saveLayer(rect.inflate(stroke * 2), Paint());

    final softBed = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke * 0.85
      ..blendMode = BlendMode.plus
      ..shader = ui.Gradient.sweep(
        c,
        [
          Colors.white.withOpacity(0.00),
          Colors.white.withOpacity(0.25),
          Colors.white.withOpacity(0.00),
        ],
        const [0.00, 0.50, 1.00],
        TileMode.clamp,
        -2.25, // ~10:30
      );
    canvas.drawArc(rect, -2.55, 0.70, false, softBed);

    final sharpLip = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke * 1.08
      ..blendMode = BlendMode.plus
      ..shader = ui.Gradient.sweep(
        c,
        [
          Colors.white.withOpacity(0.00),
          Colors.white.withOpacity(0.95),
          Colors.white.withOpacity(0.00),
        ],
        const [0.00, 0.50, 1.00],
        TileMode.clamp,
        -2.32,
      );
    canvas.drawArc(rect, -2.45, 0.46, false, sharpLip);
    canvas.restore();

    // 4) Bottom-right bounce highlight
    final bounce = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke * 0.75
      ..shader = ui.Gradient.sweep(
        c,
        [
          Colors.white.withOpacity(0.00),
          Colors.white.withOpacity(0.60),
          Colors.white.withOpacity(0.00),
        ],
        const [0.00, 0.09, 0.22],
        TileMode.clamp,
        1.00, // ~4–5 o'clock
      );
    canvas.drawArc(rect, 0.85, 1.05, false, bounce);

    // 4.5) Top-right rim flare (sparkle near ~2 o'clock)
    final rightFlare = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke * 0.90
      ..blendMode = BlendMode.plus
      ..shader = ui.Gradient.sweep(
        c,
        [
          Colors.white.withOpacity(0.00),
          Colors.white.withOpacity(0.90),
          Colors.white.withOpacity(0.00),
        ],
        const [0.00, 0.50, 1.00],
        TileMode.clamp,
        0.35,
      );
    canvas.drawArc(rect, 0.95, 0.52, false, rightFlare);

    // 5) Inner shadow (no center fill) – blur rolls inward only
    canvas.saveLayer(rect.inflate(stroke * 2), Paint());
    final innerStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke * 0.9
      ..color = Colors.black.withOpacity(0.30)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    final clipPath = Path()..addOval(rect);
    canvas.save();
    canvas.clipPath(clipPath);
    canvas.drawCircle(c, r + stroke * 0.35, innerStroke);
    canvas.restore();
    canvas.restore();

    // 6) Faint dark rim for depth
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke * 0.55
      ..shader = ui.Gradient.sweep(
        c,
        [
          Colors.black.withOpacity(0.10),
          Colors.black.withOpacity(0.00),
          Colors.black.withOpacity(0.09),
        ],
        const [0.12, 0.50, 0.88],
      );
    canvas.drawCircle(c, r, rim);
  }

  @override
  bool shouldRepaint(covariant _GlassRingPainter old) => old.stroke != stroke;
}

// // glass_ring.dart
// import 'dart:ui' as ui;
// import 'package:flutter/material.dart';
//
// /// Example usage:
// ///   Scaffold(
// ///     backgroundColor: Colors.black,
// ///     body: Center(child: GlassRing(size: 240, stroke: 12)),
// ///   );
// class GlassRing extends StatelessWidget {
//   const GlassRing({
//     super.key,
//     this.size = 220,
//     this.stroke = 12,
//   });
//
//   final double size;
//   final double stroke;
//
//   @override
//   Widget build(BuildContext context) {
//     return CustomPaint(
//       size: Size.square(size),
//       painter: _GlassRingPainter(stroke: stroke),
//     );
//   }
// }
//
// class _GlassRingPainter extends CustomPainter {
//   _GlassRingPainter({required this.stroke});
//   final double stroke;
//
//   @override
//   void paint(Canvas canvas, Size size) {
//     final c = size.center(Offset.zero);
//     final r = size.shortestSide * 0.5 - stroke * 0.8;
//     final rect = Rect.fromCircle(center: c, radius: r);
//
//     // ---------------- 1) Outer subtle glow ----------------
//     final glow = Paint()
//       ..style = PaintingStyle.stroke
//       ..strokeWidth = stroke * 0.9
//       ..color = Colors.white.withOpacity(0.10)
//       ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
//     canvas.drawCircle(c, r, glow);
//
//     // ---------------- 2) Base glass rim (with faint purple) ----------------
//     final base = Paint()
//       ..style = PaintingStyle.stroke
//       ..strokeCap = StrokeCap.round
//       ..strokeWidth = stroke
//       ..shader = ui.Gradient.sweep(
//         c,
//         [
//           const Color(0x77FFFFFF), // bright start (~11 o'clock)
//           const Color(0x00FFFFFF),
//           const Color(0x22000000), // gentle dark (~5 o'clock)
//           const Color(0x220F0018), // faint purple (~7 o'clock)
//           const Color(0x55FFFFFF), // back to bright near end
//         ],
//         const [0.00, 0.20, 0.55, 0.78, 0.98],
//         TileMode.clamp,
//         -0.35,
//       );
//     canvas.drawCircle(c, r, base);
//
//     // ---------------- 3) TOP-LEFT highlight (soft bed + sharp lip) ----------------
//     // Use an offscreen layer so BlendMode.plus blooms correctly.
//     canvas.saveLayer(rect.inflate(stroke * 2), Paint());
//
//     final softBed = Paint()
//       ..style = PaintingStyle.stroke
//       ..strokeCap = StrokeCap.round
//       ..strokeWidth = stroke * 0.85
//       ..blendMode = BlendMode.plus
//       ..shader = ui.Gradient.sweep(
//         c,
//         [
//           Colors.white.withOpacity(0.00),
//           Colors.white.withOpacity(0.25),
//           Colors.white.withOpacity(0.00),
//         ],
//         const [0.00, 0.50, 1.00],
//         TileMode.clamp,
//         -2.25, // centers around ~10:30
//       );
//     canvas.drawArc(rect, -2.55, 0.70, false, softBed); // soft, wider base
//
//     final sharpLip = Paint()
//       ..style = PaintingStyle.stroke
//       ..strokeCap = StrokeCap.round
//       ..strokeWidth = stroke * 1.08
//       ..blendMode = BlendMode.plus
//       ..shader = ui.Gradient.sweep(
//         c,
//         [
//           Colors.white.withOpacity(0.00),
//           Colors.white.withOpacity(0.95),
//           Colors.white.withOpacity(0.00),
//         ],
//         const [0.00, 0.50, 1.00],
//         TileMode.clamp,
//         -2.32, // aligned with soft bed
//       );
//     canvas.drawArc(rect, -2.45, 0.46, false, sharpLip); // short, bright lip
//     canvas.restore();
//
//     // ---------------- 4) Bottom-right bounce highlight ----------------
//     final bounce = Paint()
//       ..style = PaintingStyle.stroke
//       ..strokeCap = StrokeCap.round
//       ..strokeWidth = stroke * 0.75
//       ..shader = ui.Gradient.sweep(
//         c,
//         [
//           Colors.white.withOpacity(0.00),
//           Colors.white.withOpacity(0.60),
//           Colors.white.withOpacity(0.00),
//         ],
//         const [0.00, 0.09, 0.22],
//         TileMode.clamp,
//         1.00, // ~4–5 o’clock
//       );
//     canvas.drawArc(rect, 0.85, 1.05, false, bounce);
//
//     // ---------------- 4.5) Top-right rim flare (sparkle near ~2 o'clock) ----------------
//     final rightFlare = Paint()
//       ..style = PaintingStyle.stroke
//       ..strokeCap = StrokeCap.round
//       ..strokeWidth = stroke * 0.90
//       ..blendMode = BlendMode.plus
//       ..shader = ui.Gradient.sweep(
//         c,
//         [
//           Colors.white.withOpacity(0.00),
//           Colors.white.withOpacity(0.90),
//           Colors.white.withOpacity(0.00),
//         ],
//         const [0.00, 0.50, 1.00],
//         TileMode.clamp,
//         0.35, // phase positions peak around 1:30–2:00
//       );
//     canvas.drawArc(rect, 0.95, 0.52, false, rightFlare);
//
//     // ---------------- 5) Inner shadow without center fill ----------------
//     // Draw a blurred stroke outside the circle while clipping to circle,
//     // so blur rolls inward only.
//     canvas.saveLayer(rect.inflate(stroke * 2), Paint());
//     final innerStroke = Paint()
//       ..style = PaintingStyle.stroke
//       ..strokeWidth = stroke * 0.9
//       ..color = Colors.black.withOpacity(0.30)
//       ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
//     final clipPath = Path()..addOval(rect);
//     canvas.save();
//     canvas.clipPath(clipPath);
//     canvas.drawCircle(c, r + stroke * 0.35, innerStroke);
//     canvas.restore();
//     canvas.restore();
//
//     // ---------------- 6) Faint dark rim for depth ----------------
//     final rim = Paint()
//       ..style = PaintingStyle.stroke
//       ..strokeWidth = stroke * 0.55
//       ..shader = ui.Gradient.sweep(
//         c,
//         [
//           Colors.black.withOpacity(0.10),
//           Colors.black.withOpacity(0.00),
//           Colors.black.withOpacity(0.09),
//         ],
//         const [0.12, 0.50, 0.88],
//       );
//     canvas.drawCircle(c, r, rim);
//   }
//
//   @override
//   bool shouldRepaint(covariant _GlassRingPainter old) => old.stroke != stroke;
// }
// glass_ring.dart


/// Example:
/// Center(
///   child: GlassRing(
///     size: 240,
///     stroke: 12,
///     clipChild: true,
///     child: Icon(Icons.favorite, size: 64, color: Colors.pinkAccent),
///   ),
/// )