import 'dart:math';
import 'package:flutter/material.dart';

class TriquetraIcon extends StatelessWidget {
  final double size;
  const TriquetraIcon({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Image.asset(
        'assets/icons/CelionClean.png',
        fit: BoxFit.contain,
      ),
    );
  }
}
