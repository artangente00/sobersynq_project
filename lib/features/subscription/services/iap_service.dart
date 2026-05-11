// =============================================================================
// FILE: lib/features/subscription/services/iap_service.dart
// =============================================================================

import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart'; // ✅ ADDED: For Color, Icon, Icons
import 'package:get/get.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import '../models/subscription_models.dart';
import 'subscription_manager.dart';

// Product IDs Configuration
class IAPConfig {
  // Product IDs (must match App Store Connect and Google Play Console)
  static const String premiumMonthly = 'com.sobersynq.premium.monthly';
  static const String premiumYearly = 'com.sobersynq.premium.yearly';
  static const String premiumYearlyOnetime =
      'com.sobersynq.premium.onetime';
  static const String wearablesMonthly = 'com.sobersynq.wearables.monthly';
  static const String wearablesYearly = 'com.sobersynq.wearables.yearly';

  static const List<String> allProductIds = [
    premiumMonthly,
    premiumYearly,
    premiumYearlyOnetime,
    wearablesMonthly,
    wearablesYearly,
  ];
}

class IAPService {
  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  List<ProductDetails> _products = [];
  List<ProductDetails> get products => _products;

  Future<void> initialize() async {
    // Listen to purchase updates
    _subscription = _iap.purchaseStream.listen(
      _handlePurchaseUpdate,
      onDone: () => _subscription?.cancel(),
      onError: (error) {
        if (kDebugMode) {
          print('Purchase stream error: $error');
        }
      },
    );

    // Load products
    await loadProducts();

    // Restore purchases on app start
    await restorePurchases();
  }

  Future<void> loadProducts() async {
    final available = await _iap.isAvailable();
    if (!available) {
      if (kDebugMode) {
        print('IAP not available');
      }
      return;
    }

    final response = await _iap.queryProductDetails(
      IAPConfig.allProductIds.toSet(),
    );

    if (response.error != null) {
      if (kDebugMode) {
        print('Error loading products: ${response.error}');
      }
      return;
    }

    _products = response.productDetails;

    if (kDebugMode) {
      print('Loaded ${_products.length} products');
      for (var product in _products) {
        print('Product: ${product.id} - ${product.title} - ${product.price}');
      }
    }
  }

  Future<void> purchaseSubscription(String productId) async {
    final product = _products.firstWhere(
      (p) => p.id == productId,
      orElse: () => throw Exception('Product not found: $productId'),
    );

    final purchaseParam = PurchaseParam(productDetails: product);

    try {
      // Use buyNonConsumable for subscriptions
      await _iap.buyNonConsumable(purchaseParam: purchaseParam);
    } catch (e) {
      if (kDebugMode) {
        print('Purchase error: $e');
      }
      rethrow;
    }
  }

  Future<void> restorePurchases() async {
    try {
      await _iap.restorePurchases();
    } catch (e) {
      if (kDebugMode) {
        print('Restore error: $e');
      }
    }
  }

  void _handlePurchaseUpdate(List<PurchaseDetails> purchases) {
    for (var purchase in purchases) {
      if (purchase.status == PurchaseStatus.pending) {
        // Show pending UI
        _showPendingUI();
      } else if (purchase.status == PurchaseStatus.error) {
        // Handle error
        _handleError(purchase.error!);
      } else if (purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored) {
        // Verify purchase with your backend
        _verifyAndDeliverProduct(purchase);
      }

      // Complete purchase
      if (purchase.pendingCompletePurchase) {
        _iap.completePurchase(purchase);
      }
    }
  }

  Future<void> _verifyAndDeliverProduct(PurchaseDetails purchase) async {
    // ✅ NEW: Integrate with SubscriptionManager
    try {
      // Get SubscriptionManager instance
      final subscriptionManager = Get.find<SubscriptionManager>();

      // Determine tier from product ID
      SubscriptionTier tier;
      if (purchase.productID.contains('premium')) {
        tier = SubscriptionTier.premium;
      } else if (purchase.productID.contains('wearables')) {
        tier = SubscriptionTier.wearables;
      } else {
        tier = SubscriptionTier.free;
      }

      // Update subscription state
      await subscriptionManager.updateSubscriptionFromPurchase(
        tier: tier,
        productId: purchase.productID,
        purchaseToken: purchase.verificationData.serverVerificationData,
        platform: Platform.isIOS ? 'ios' : 'android',
      );

      // Show success message
      if (kDebugMode) {
        print('Purchase successful: ${purchase.productID}');
      }

      // Navigate back to previous screen and show success
      Get.back(); // Close paywall
      Get.snackbar(
        'Welcome to ${tier == SubscriptionTier.premium ? 'Premium' : 'Wearables'}!',
        tier == SubscriptionTier.premium
            ? 'You now have 20 daily Celion conversations!'
            : 'You now have unlimited Celion access!',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF4CAF50),
        colorText: const Color(0xFFFFFFFF),
        duration: const Duration(seconds: 3),
        icon: const Icon(Icons.check_circle, color: Color(0xFFFFFFFF)),
      );
    } catch (e) {
      if (kDebugMode) {
        print('Verification failed: $e');
      }

      // Show error to user
      Get.snackbar(
        'Purchase Error',
        'Purchase completed but couldn\'t update your account. Please contact support.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF9800),
        colorText: const Color(0xFFFFFFFF),
        duration: const Duration(seconds: 5),
      );
    }
  }

  void _showPendingUI() {
    // Show loading indicator
    if (kDebugMode) {
      print('Purchase pending...');
    }

    Get.snackbar(
      'Processing Purchase',
      'Please wait while we process your purchase...',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: const Color(0xFFFFFFFF),
      duration: const Duration(seconds: 2),
      showProgressIndicator: true,
    );
  }

  void _handleError(IAPError error) {
    if (kDebugMode) {
      print('Purchase error: ${error.message}');
    }

    // Show error message to user
    Get.snackbar(
      'Purchase Failed',
      error.message ?? 'An error occurred during purchase',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFFFF5252),
      colorText: const Color(0xFFFFFFFF),
      duration: const Duration(seconds: 4),
    );
  }

  void dispose() {
    _subscription?.cancel();
  }

  // Helper method to get product by ID
  ProductDetails? getProduct(String productId) {
    try {
      return _products.firstWhere((p) => p.id == productId);
    } catch (e) {
      return null;
    }
  }
}
