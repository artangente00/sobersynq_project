// lib/services/waitlist_service.dart
import 'dart:math';
import '../models/waitlist_data.dart';
// TODO: Replace with your actual backend service (Firebase, Supabase, etc.)

class WaitlistService {
  /// Submit user to waitlist
  static Future<void> submitWaitlist(WaitlistData data) async {
    // TODO: Implement actual API call to your backend
    // Example with Firebase:
    // await FirebaseFirestore.instance.collection('dating_waitlist').add(data.toJson());

    // For now, simulate network delay
    await Future.delayed(const Duration(seconds: 1));
    print('Waitlist submission: ${data.toJson()}');
  }

  /// Get waitlist count for a specific city
  static Future<int> getWaitlistCount(String city, String state) async {
    // TODO: Implement actual API call to get count
    // Example with Firebase:
    // final snapshot = await FirebaseFirestore.instance
    //     .collection('dating_waitlist')
    //     .where('city', isEqualTo: city)
    //     .where('state', isEqualTo: state)
    //     .get();
    // return snapshot.docs.length;

    // For now, return random count for demo
    await Future.delayed(const Duration(milliseconds: 500));
    return Random().nextInt(150) + 50; // Random between 50-200
  }

  /// Generate or retrieve user's referral code
  static Future<String> getUserReferralCode() async {
    // TODO: Implement actual referral code generation/retrieval
    // This should be unique per user and stored in their profile

    await Future.delayed(const Duration(milliseconds: 300));
    return _generateReferralCode();
  }

  static String _generateReferralCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return String.fromCharCodes(
      Iterable.generate(
        8,
        (_) => chars.codeUnitAt(random.nextInt(chars.length)),
      ),
    );
  }

  /// Track referral usage
  static Future<void> trackReferral(String referralCode) async {
    // TODO: Implement referral tracking
    await Future.delayed(const Duration(milliseconds: 300));
    print('Referral tracked: $referralCode');
  }
}
