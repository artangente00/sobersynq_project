// =============================================================================
// FILE: lib/features/subscription/services/subscription_manager.dart
// =============================================================================

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../../core/services/firebase_auth_service.dart';
import '../../../core/services/firestore_service.dart';
import '../models/subscription_models.dart';
import 'iap_service.dart';

class SubscriptionManager extends GetxController {
  final IAPService _iapService;
  final FirebaseAuthService _authService;
  final FirestoreService _firestoreService;

  // Observable subscription state
  final Rx<UserSubscription> currentSubscription = UserSubscription(
    tier: SubscriptionTier.free,
    isActive: false,
    lastResetDate: DateTime.now(),
    celionUsesRemaining: 3,
  ).obs;

  StreamSubscription<UserSubscription>? _subscriptionStream;

  SubscriptionManager({
    required IAPService iapService,
    required FirebaseAuthService authService,
    required FirestoreService firestoreService,
  }) : _iapService = iapService,
       _authService = authService,
       _firestoreService = firestoreService;

  @override
  void onInit() {
    super.onInit();
    _setupSubscriptionListener();
  }

  @override
  void onClose() {
    _subscriptionStream?.cancel();
    super.onClose();
  }

  /// Listen to Firestore subscription changes in real-time
  void _setupSubscriptionListener() {
    final userId = _authService.currentUser?.uid;
    if (userId == null) return;

    _subscriptionStream = _firestoreService.subscriptionStream(userId).listen((
      subscription,
    ) {
      currentSubscription.value = subscription;
      _resetDailyUsageIfNeeded();
    });
  }

  Future<void> loadSubscriptionState() async {
    final userId = _authService.currentUser?.uid;
    if (userId == null) return;

    try {
      final subscription = await _firestoreService.getUserSubscription(userId);
      currentSubscription.value = subscription;
      _resetDailyUsageIfNeeded();
    } catch (e) {
      if (kDebugMode) {
        print('Error loading subscription: $e');
      }
    }
  }

  void _resetDailyUsageIfNeeded() {
    final sub = currentSubscription.value;
    if (sub.features.hasUnlimitedCelion) return;

    final now = DateTime.now();
    final resetAt = sub.celionUsesResetAt;

    // Window has expired — reset the count
    if (resetAt != null && !now.isBefore(resetAt)) {
      _resetDailyUsage();
      return;
    }

    // Repair: stuck at 0 with no reset scheduled (migration safety)
    if (resetAt == null && sub.remainingCelionUses <= 0) {
      _resetDailyUsage();
    }
    // Window starts lazily on first send — no proactive backfill needed
  }

  Future<void> _resetDailyUsage() async {
    final userId = _authService.currentUser?.uid;
    if (userId == null) return;

    try {
      final sub = currentSubscription.value;
      final tier = sub.tier;

      // Calculate new limits based on tier
      final newLimit = _dailyLimitForTier(tier);
      final now = DateTime.now();

      await _firestoreService.updateUserSubscription(userId, {
        'celionUsesRemaining': newLimit,
        'celionUsesResetAt': null, // window hasn't started for new period
        'lastResetDate': Timestamp.fromDate(now),
      });

      currentSubscription.value = UserSubscription(
        tier: sub.tier,
        productId: sub.productId,
        expiryDate: sub.expiryDate,
        isActive: sub.isActive,
        celionUsesRemaining: newLimit,
        celionUsesResetAt: null, // window starts lazily on first send
        lastResetDate: now,
      );

      if (kDebugMode) {
        print('✅ Daily usage reset: $newLimit uses');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Failed to reset daily usage: $e');
      }
    }
  }

  DateTime _getNextResetTime() {
    final now = DateTime.now();
    // Reset at midnight tomorrow
    return DateTime(now.year, now.month, now.day + 1);
  }

  int _dailyLimitForTier(SubscriptionTier tier) {
    if (tier == SubscriptionTier.wearables) return -1;
    if (tier == SubscriptionTier.premium) return -1;
    return 10;
  }

  /// Check if user can use Celion and decrement usage
  Future<bool> useCelion() async {
    final userId = _authService.currentUser?.uid;
    if (userId == null) return false;

    _resetDailyUsageIfNeeded();

    final sub = currentSubscription.value;

    if (sub.features.hasUnlimitedCelion) return true;

    if (sub.remainingCelionUses <= 0) return false;

    try {
      final nextRemaining = sub.remainingCelionUses - 1;
      final updates = <String, dynamic>{
        'celionUsesRemaining': FieldValue.increment(-1),
      };

      // Start 5-hour window on first message in a new period
      DateTime? newResetAt;
      if (sub.celionUsesResetAt == null) {
        newResetAt = DateTime.now().add(const Duration(hours: 5));
        updates['celionUsesResetAt'] = Timestamp.fromDate(newResetAt);
      }

      // Optimistic local update before Firestore write (prevents rapid-send race)
      currentSubscription.value = UserSubscription(
        tier: sub.tier,
        productId: sub.productId,
        expiryDate: sub.expiryDate,
        isActive: sub.isActive,
        celionUsesRemaining: nextRemaining,
        celionUsesResetAt: newResetAt ?? sub.celionUsesResetAt,
        lastResetDate: sub.lastResetDate,
      );

      await _firestoreService.updateUserSubscription(userId, updates);

      return true;
    } catch (e) {
      if (kDebugMode) print('❌ Failed to use Celion: $e');
      return false;
    }
  }

  /// Called by IAPService after successful purchase
  Future<void> updateSubscriptionFromPurchase({
    required SubscriptionTier tier,
    required String productId,
    required String purchaseToken,
    required String platform,
  }) async {
    final userId = _authService.currentUser?.uid;
    if (userId == null) return;

    try {
      // Calculate limits based on tier
      int celionLimit;
      DateTime resetAt = _getNextResetTime();
      final now = DateTime.now();

      if (tier == SubscriptionTier.wearables) {
        celionLimit = -1; // Unlimited
      } else if (tier == SubscriptionTier.premium) {
        celionLimit = 20;
      } else {
        celionLimit = 3;
      }

      // Update Firestore
      await _firestoreService.updateUserSubscription(userId, {
        'tier': tier.name,
        'productId': productId,
        'purchaseToken': purchaseToken,
        'platform': platform,
        'purchasedAt': FieldValue.serverTimestamp(),
        'celionUsesRemaining': celionLimit,
        'celionUsesResetAt': Timestamp.fromDate(resetAt),
        'lastResetDate': Timestamp.fromDate(now),
      });

      currentSubscription.value = UserSubscription(
        tier: tier,
        productId: productId,
        expiryDate: currentSubscription.value.expiryDate,
        isActive: true,
        celionUsesRemaining: celionLimit,
        celionUsesResetAt: resetAt,
        lastResetDate: now,
      );

      // The subscription listener will automatically update currentSubscription
      if (kDebugMode) {
        print('✅ Subscription updated to ${tier.name}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Failed to update subscription: $e');
      }
      rethrow;
    }
  }

  bool hasFeature(String featureName) {
    final features = currentSubscription.value.features;

    switch (featureName) {
      case 'celion':
        return currentSubscription.value.remainingCelionUses > 0 ||
            features.hasUnlimitedCelion;
      case '12_steps_full':
        return features.has12StepsFull;
      case 'premium_meditation':
        return features.hasPremiumMeditation;
      case 'advanced_insights':
        return features.hasAdvancedInsights;
      case 'wearables':
        return features.hasWearableIntegration;
      case 'dating_boosts':
        return features.hasDatingBoosts;
      default:
        return false;
    }
  }

  Future<void> purchaseSubscription(String productId) async {
    await _iapService.purchaseSubscription(productId);
  }

  Future<void> restorePurchases() async {
    await _iapService.restorePurchases();
  }
}
