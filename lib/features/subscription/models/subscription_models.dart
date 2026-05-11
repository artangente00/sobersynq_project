// =============================================================================
// FILE: lib/features/subscription/models/subscription_models.dart
// =============================================================================
enum SubscriptionTier { free, premium, wearables }

class SubscriptionFeatures {
  final int celionDailyLimit;
  final bool hasUnlimitedCelion;
  final bool has12StepsFull;
  final bool hasPremiumMeditation;
  final bool hasAdvancedInsights;
  final bool hasWearableIntegration;
  final bool hasDatingBoosts;

  const SubscriptionFeatures({
    required this.celionDailyLimit,
    this.hasUnlimitedCelion = false,
    this.has12StepsFull = false,
    this.hasPremiumMeditation = false,
    this.hasAdvancedInsights = false,
    this.hasWearableIntegration = false,
    this.hasDatingBoosts = false,
  });

  static const free = SubscriptionFeatures(celionDailyLimit: 10);

  static const premium = SubscriptionFeatures(
    celionDailyLimit: -1,
    hasUnlimitedCelion: true,
    has12StepsFull: true,
    hasPremiumMeditation: true,
    hasAdvancedInsights: true,
    hasDatingBoosts: true,
  );

  static const wearables = SubscriptionFeatures(
    celionDailyLimit: -1, // unlimited
    hasUnlimitedCelion: true,
    has12StepsFull: true,
    hasPremiumMeditation: true,
    hasAdvancedInsights: true,
    hasWearableIntegration: true,
    hasDatingBoosts: true,
  );
}

class UserSubscription {
  final SubscriptionTier tier;
  final String? productId;
  final DateTime? expiryDate;
  final bool isActive;
  final int celionUsesRemaining; // ✅ Changed from celionUsesToday
  final DateTime? celionUsesResetAt; // ✅ Added reset time
  final DateTime lastResetDate;

  UserSubscription({
    required this.tier,
    this.productId,
    this.expiryDate,
    required this.isActive,
    this.celionUsesRemaining = 10,
    this.celionUsesResetAt,
    required this.lastResetDate,
  });

  SubscriptionFeatures get features {
    switch (tier) {
      case SubscriptionTier.free:
        return SubscriptionFeatures.free;
      case SubscriptionTier.premium:
        return SubscriptionFeatures.premium;
      case SubscriptionTier.wearables:
        return SubscriptionFeatures.wearables;
    }
  }

  bool canUseCelion() {
    if (features.hasUnlimitedCelion) return true;
    return celionUsesRemaining > 0;
  }

  int get remainingCelionUses {
    if (features.hasUnlimitedCelion) return -1; // unlimited
    return celionUsesRemaining;
  }
}


