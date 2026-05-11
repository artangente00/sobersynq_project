import 'dart:math' show asin, cos, pi, sin, sqrt;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import '../models/work_exchange_model.dart';

/// Service for geo-filtering job posts based on location
/// Uses haversine formula for distance calculations
class GeoFilterService {
  static const double _earthRadiusMiles = 3958.8;
  static const double _earthRadiusKm = 6371.0;

  /// Calculate distance between two points using haversine formula
  /// Returns distance in miles by default
  double calculateDistance({
    required double lat1,
    required double lon1,
    required double lat2,
    required double lon2,
    bool useKilometers = false,
  }) {
    final dLat = _degreesToRadians(lat2 - lat1);
    final dLon = _degreesToRadians(lon2 - lon1);

    final a = (sin(dLat / 2) * sin(dLat / 2)) +
        (cos(_degreesToRadians(lat1)) *
            cos(_degreesToRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2));

    final c = 2 * asin(sqrt(a));
    final radius = useKilometers ? _earthRadiusKm : _earthRadiusMiles;

    return radius * c;
  }

  /// Convert degrees to radians
  double _degreesToRadians(double degrees) {
    return degrees * pi / 180;
  }

  /// Filter posts by distance from a given location
  /// Returns posts within the specified radius (in miles)
  List<WorkExchangePost> filterPostsByDistance({
    required List<WorkExchangePost> posts,
    required double userLat,
    required double userLon,
    required double radiusMiles,
  }) {
    return posts.where((post) {
      final distance = calculateDistance(
        lat1: userLat,
        lon1: userLon,
        lat2: post.location.latitude,
        lon2: post.location.longitude,
      );
      return distance <= radiusMiles;
    }).toList();
  }

  /// Sort posts by distance from user location (nearest first)
  List<WorkExchangePost> sortPostsByDistance({
    required List<WorkExchangePost> posts,
    required double userLat,
    required double userLon,
  }) {
    final postsWithDistance = posts.map((post) {
      final distance = calculateDistance(
        lat1: userLat,
        lon1: userLon,
        lat2: post.location.latitude,
        lon2: post.location.longitude,
      );
      return {'post': post, 'distance': distance};
    }).toList();

    postsWithDistance.sort((a, b) =>
        (a['distance'] as double).compareTo(b['distance'] as double));

    return postsWithDistance
        .map((item) => item['post'] as WorkExchangePost)
        .toList();
  }

  /// Get user's current location
  /// Requests permissions if not already granted
  Future<Position> getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Check if location services are enabled
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Location services are disabled. Please enable them in settings.');
    }

    // Check location permissions
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Location permissions are denied');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Location permissions are permanently denied. Please enable them in app settings.',
      );
    }

    // Get current position
    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  /// Calculate bounding box for geo-queries
  /// Returns [minLat, maxLat, minLon, maxLon]
  /// Note: This is a simplified approach. For production, consider using
  /// GeoFlutterFire or similar for proper geohashing
  Map<String, double> calculateBoundingBox({
    required double centerLat,
    required double centerLon,
    required double radiusMiles,
  }) {
    // Approximate degrees per mile
    final latDegreesPerMile = 1 / 69.0;
    final lonDegreesPerMile = 1 / (69.0 * cos(_degreesToRadians(centerLat)));

    final latDelta = radiusMiles * latDegreesPerMile;
    final lonDelta = radiusMiles * lonDegreesPerMile;

    return {
      'minLat': centerLat - latDelta,
      'maxLat': centerLat + latDelta,
      'minLon': centerLon - lonDelta,
      'maxLon': centerLon + lonDelta,
    };
  }

  /// Get posts within radius using Firestore geo-query
  /// This uses a bounding box approach - filter results further with
  /// calculateDistance for accurate circular radius
  Future<List<WorkExchangePost>> getPostsNearLocation({
    required double centerLat,
    required double centerLon,
    required double radiusMiles,
    int limit = 50,
  }) async {
    try {
      final bounds = calculateBoundingBox(
        centerLat: centerLat,
        centerLon: centerLon,
        radiusMiles: radiusMiles,
      );

      final snapshot = await FirebaseFirestore.instance
          .collection('work_service_exchange')
          .where('isActive', isEqualTo: true)
          .where('location',
              isGreaterThan: GeoPoint(bounds['minLat']!, bounds['minLon']!))
          .where('location',
              isLessThan: GeoPoint(bounds['maxLat']!, bounds['maxLon']!))
          .limit(limit)
          .get();

      final allPosts = snapshot.docs
          .map((doc) => WorkExchangePost.fromFirestore(doc))
          .toList();

      // Filter to exact radius using haversine
      return filterPostsByDistance(
        posts: allPosts,
        userLat: centerLat,
        userLon: centerLon,
        radiusMiles: radiusMiles,
      );
    } catch (e) {
      throw Exception('Failed to get posts near location: $e');
    }
  }

  /// Format distance for display
  String formatDistance(double miles) {
    if (miles < 0.1) {
      return 'Nearby';
    } else if (miles < 1) {
      return '${(miles * 5280).round()} ft';
    } else if (miles < 10) {
      return '${miles.toStringAsFixed(1)} mi';
    } else {
      return '${miles.round()} mi';
    }
  }

  /// Get distance between post and user location
  double getDistanceToPost({
    required WorkExchangePost post,
    required double userLat,
    required double userLon,
  }) {
    return calculateDistance(
      lat1: userLat,
      lon1: userLon,
      lat2: post.location.latitude,
      lon2: post.location.longitude,
    );
  }

  /// Check if location permissions are granted
  Future<bool> hasLocationPermission() async {
    final permission = await Geolocator.checkPermission();
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  /// Request location permissions
  Future<bool> requestLocationPermission() async {
    final permission = await Geolocator.requestPermission();
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  /// Open app settings for location permissions
  Future<void> openLocationSettings() async {
    await Geolocator.openLocationSettings();
  }

  /// Get location permission status
  Future<LocationPermission> getPermissionStatus() async {
    return await Geolocator.checkPermission();
  }

  /// Check if location services are enabled
  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }
}
