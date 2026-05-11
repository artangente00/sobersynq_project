import 'dart:math' as math;
import 'package:flutter/widgets.dart';

class UiScale {
  UiScale._();

  static const double _designWidth = 390.0;
  static const double _minScale = 0.85;
  static const double _maxScale = 1.4;
  static double _scale = 1.0;
  static const double _lockedTextScale = 1.0;

  static Size _screenSize = Size.zero;
  static EdgeInsets _safePadding = EdgeInsets.zero;

  static void updateFrom(
    BuildContext context, {
    BoxConstraints? constraints,
    MediaQueryData? mediaQueryData,
  }) {
    final mediaQuery = mediaQueryData ?? MediaQuery.of(context);
    final constrainedSize = constraints?.biggest;
    final size = (constrainedSize != null && constrainedSize.isFinite)
        ? constrainedSize
        : mediaQuery.size;

    _screenSize = size;
    _safePadding = mediaQuery.padding;

    final safeWidth = size.width - _safePadding.horizontal;
    final safeHeight = size.height - _safePadding.vertical;
    final shortestSide = math.max(1.0, math.min(safeWidth, safeHeight));

    final scale = shortestSide / _designWidth;
    _scale = scale.clamp(_minScale, _maxScale);
  }

  static double s(double value) => value * _scale;

  static double w(double percent) => _screenSize.width * (percent / 100);

  static double h(double percent) => _screenSize.height * (percent / 100);

  static double sp(double value) {
    final shortestSide = math.max(
      1.0,
      math.min(_screenSize.width, _screenSize.height),
    );
    return value * (shortestSide / _designWidth);
  }

  static bool get isTablet => _screenSize.shortestSide >= 600;

  static double cardWidth(
    double maxWidth, {
    double max = 180,
    double gap = 12,
  }) {
    final raw = (maxWidth - gap) / 2;
    return math.min(max, raw);
  }

  // ✅ ADDED - Clamp text scale factor to prevent extreme text sizes
  static double clampTextScale(double minScale, double maxScale) {
    return _lockedTextScale.clamp(minScale, maxScale);
  }

  static MediaQueryData enforceStableMediaQuery(
    MediaQueryData data, {
    double? devicePixelRatio,
  }) {
    return data.copyWith(
      textScaler: const TextScaler.linear(_lockedTextScale),
      devicePixelRatio: devicePixelRatio ?? data.devicePixelRatio,
    );
  }
}
