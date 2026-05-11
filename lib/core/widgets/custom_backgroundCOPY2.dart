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
        // SVG Background
        SvgPicture.asset('assets/images/HD_Background.svg', fit: BoxFit.cover),

        // Dim overlay: adjust opacity as needed (0.0 - 1.0)
        Container(color: Colors.black.withOpacity(0.4)),

        // Foreground content
        child,
      ],
    );
  }
}
