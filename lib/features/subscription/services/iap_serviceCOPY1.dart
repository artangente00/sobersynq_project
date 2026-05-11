// =============================================================================
// FILE: lib/features/subscription/services/iap_service.dart
// =============================================================================

import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import '../models/subscription_models.dart';

// Product IDs Configuration
class IAPConfig {
  // Product IDs (must match App Store Connect and Google Play Console)
  static const String premiumMonthly = 'com.sobersynq.premium.monthly';
  static const String premiumYearly = 'com.sobersynq.premium.yearly';
  static const String premiumYearlyOnetime =
      'com.sobersynq.premium.yearly.onetime';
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
    // IMPORTANT: Verify purchase with your backend server
    // This prevents fraud and ensures purchases are legitimate

    try {
      // Example backend call:
      // final firestoreService = Get.find<FirestoreService>();
      // await firestoreService.verifyPurchase(
      //   productId: purchase.productID,
      //   purchaseToken: purchase.verificationData.serverVerificationData,
      //   platform: Platform.isIOS ? 'ios' : 'android',
      // );

      // Update local subscription state
      await _updateSubscriptionState(purchase.productID);

      // Show success message
      if (kDebugMode) {
        print('Purchase successful: ${purchase.productID}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Verification failed: $e');
      }
    }
  }

  Future<void> _updateSubscriptionState(String productId) async {
    // Update user's subscription in your database
    // This should be done on your backend after verification
    // Example:
    // final firestoreService = Get.find<FirestoreService>();
    // await firestoreService.updateUserSubscription(productId);
  }

  void _showPendingUI() {
    // Show loading indicator
    // You can use Get.snackbar or your preferred method
    if (kDebugMode) {
      print('Purchase pending...');
    }
  }

  void _handleError(IAPError error) {
    if (kDebugMode) {
      print('Purchase error: ${error.message}');
    }
    // Show error message to user
    // Example: Get.snackbar('Error', error.message);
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
