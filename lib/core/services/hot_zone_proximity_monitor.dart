// lib/core/services/hot_zone_proximity_monitor.dart
//
// HotZoneProximityMonitor
//
// Plain Dart class (not GetxService) — instantiated by RelapseReportScreen
// to request location permission and get the user's current position for
// hot zone correlation.
//
// Uses geolocator (already in pubspec).

import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

class HotZoneProximityMonitor {
  // ─── Request location permission ─────────────────────────────────────
  Future<bool> requestPermission() async {
    final status = await Permission.location.request();
    return status.isGranted;
  }

  // ─── Get current device position ─────────────────────────────────────
  Future<Position?> getCurrentPosition() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return null;
      }
      if (permission == LocationPermission.deniedForever) return null;

      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 10),
      );
    } catch (_) {
      return null;
    }
  }
}
