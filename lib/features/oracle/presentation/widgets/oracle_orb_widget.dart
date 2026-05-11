import 'package:flutter/material.dart';

class OracleOrbWidget extends StatelessWidget {
  final double size;
  final bool isGlowing;

  const OracleOrbWidget({
    super.key,
    this.size = 120,
    this.isGlowing = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: isGlowing ? [
          BoxShadow(
            color: const Color(0xFFD4AF37).withOpacity(0.3),
            blurRadius: 20,
            spreadRadius: 5,
          ),
          BoxShadow(
            color: const Color(0xFF8B5CF6).withOpacity(0.2),
            blurRadius: 30,
            spreadRadius: 10,
          ),
        ] : null,
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              const Color(0xFFD4AF37).withOpacity(0.8),
              const Color(0xFF8B5CF6).withOpacity(0.6),
              const Color(0xFF664D99).withOpacity(0.4),
            ],
            stops: const [0.0, 0.7, 1.0],
          ),
        ),
        child: Center(
          child: Container(
            width: size * 0.4,
            height: size * 0.4,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.9),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.visibility,
              color: Color(0xFF664D99),
              size: 40,
            ),
          ),
        ),
      ),
    );
  }
}
