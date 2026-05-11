import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class CustomBackground extends StatelessWidget {
  final Widget child;
  const CustomBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // ✅ TRY SVG FIRST - HD_Background.svg
        SvgPicture.asset(
          'assets/images/HD_Background.svg',
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          placeholderBuilder: (_) => _buildJpegFallback(),
        ),

        // Dim overlay: adjust opacity as needed (0.0 - 1.0)
        Container(color: Colors.black.withOpacity(0.4)),

        // Foreground content
        child,
      ],
    );
  }

  // ✅ FALLBACK 1: Try JPEG background if SVG fails
  Widget _buildJpegFallback() {
    return Image.asset(
      'assets/images/background.jpeg',
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => _buildGradientFallback(),
    );
  }

  // ✅ FALLBACK 2: Beautiful gradient if both SVG and JPEG fail
  Widget _buildGradientFallback() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF0A0E27), // Dark blue
            Color(0xFF1A1F3A), // Medium blue
            Color(0xFF0F1629), // Dark blue
          ],
          stops: [0.0, 0.5, 1.0],
        ),
      ),
    );
  }
}
