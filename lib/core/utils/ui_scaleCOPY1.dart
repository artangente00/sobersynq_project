import 'dart:math' as math;

import 'package:flutter/widgets.dart';

class UiScale {
  UiScale._();

  static double _scale = 1.0;
  static double _textScale = 1.0;

  static void updateFrom(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final width = size.width;
    final scale = width / 390.0;
    _scale = scale.clamp(0.85, 1.1);
    _textScale = MediaQuery.textScalerOf(context).scale(1.0);
  }

  static double s(double value) => value * _scale;

  static double clampTextScale(double min, double max) {
    return _textScale.clamp(min, max);
  }

  static double cardWidth(double maxWidth, {double max = 180, double gap = 12}) {
    final raw = (maxWidth - gap) / 2;
    return math.min(max, raw);
  }
}
