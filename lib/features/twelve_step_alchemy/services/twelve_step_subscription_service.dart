// =============================================================================
// FILE: lib/features/twelve_step_alchemy/services/twelve_step_subscription_service.dart
// =============================================================================

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:sober_synq/features/subscription/services/subscription_manager.dart';
import 'package:sober_synq/features/subscription/services/iap_service.dart';
import 'package:sober_synq/features/subscription/screens/paywall_screen.dart';
import 'package:sober_synq/features/subscription/models/subscription_models.dart';

/// Service to handle 12 Step feature access based on subscription tier
class TwelveStepSubscriptionService extends GetxService {
  final SubscriptionManager _subscriptionManager;

  TwelveStepSubscriptionService(this._subscriptionManager);

  /// Check if user is on free tier
  bool isFreeTier() {
    return _subscriptionManager.currentSubscription.value.tier ==
        SubscriptionTier.free;
  }

  /// Check if user can access a specific step
  Future<bool> canAccessStep(int stepNumber) async {
    final tier = _subscriptionManager.currentSubscription.value.tier;

    // Free tier: only Step 1
    if (tier == SubscriptionTier.free) {
      return stepNumber == 1;
    }

    // Premium and Wearables: all steps
    return true;
  }

  /// Get remaining Celion AI uses for the day
  int getRemainingCelionUses() {
    return _subscriptionManager.currentSubscription.value.celionUsesRemaining;
  }

  /// Get max Celion AI uses based on tier
  int getMaxCelionUses() {
    final tier = _subscriptionManager.currentSubscription.value.tier;

    switch (tier) {
      case SubscriptionTier.free:
        return 3;
      case SubscriptionTier.premium:
        return 50;
      case SubscriptionTier.wearables:
        return 100;
    }
  }

  /// Show paywall when user tries to access locked step
  Future<void> showStepLockedPaywall(
    BuildContext context,
    int stepNumber,
  ) async {
    final iapService = Get.find<IAPService>();

    // Track paywall view
    trackPaywallView('step_$stepNumber');

    // Show dialog explaining the limitation
    final shouldShowPaywall = await Get.dialog<bool>(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF1a0b2e),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🔒', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 16),
              const Text(
                'Step Locked',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Step $stepNumber is available with Premium.\n\nUpgrade to unlock all 12 steps and unlimited AI guidance.',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.7),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        backgroundColor: Colors.white.withOpacity(0.1),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Maybe Later',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7B5BFF),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Upgrade Now',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (shouldShowPaywall == true) {
      // Navigate to paywall
      if (!context.mounted) return;

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => PaywallScreen(
            iapService: iapService,
            subscriptionManager: _subscriptionManager,
          ),
        ),
      );
    }
  }

  /// Track paywall view for analytics
  void trackPaywallView(String source) {
    // TODO: Add your analytics tracking here
    // Example: Analytics.logEvent('paywall_viewed', {'source': source});
    debugPrint('📊 Paywall viewed from: $source');
  }

  /// Check if user has Celion uses remaining
  bool hasCelionUsesRemaining() {
    return getRemainingCelionUses() > 0;
  }
}
