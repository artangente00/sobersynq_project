import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SubscriptionService extends GetxService {
  static const String _monthlyProductId = 'sober_synq_monthly_premium';
  static const String _subscriptionStatusKey = 'subscription_status';
  static const String _subscriptionExpiryKey = 'subscription_expiry';
  static const String _chatUsageKey = 'chat_usage_count';
  static const String _chatUsageDateKey = 'chat_usage_date';
  // Remove free tier cap for Celion oracle chat/voice
  static const int _freeChatLimit = 999999;
  
  final InAppPurchase _inAppPurchase = InAppPurchase.instance;
  late StreamSubscription<List<PurchaseDetails>> _subscription;
  
  final RxBool isSubscribed = false.obs;
  final RxBool isLoading = false.obs;
  final RxString subscriptionStatus = 'Free'.obs;
  final Rx<DateTime?> subscriptionExpiry = Rx<DateTime?>(null);
  final RxInt chatUsageCount = 0.obs;
  final Rx<DateTime?> lastChatUsageDate = Rx<DateTime?>(null);
  
  List<ProductDetails> _products = [];
  
  @override
  Future<void> onInit() async {
    super.onInit();
    await _initializeService();
  }
  
  @override
  void onClose() {
    _subscription.cancel();
    super.onClose();
  }
  
  Future<void> _initializeService() async {
    if (kIsWeb) {
      debugPrint('Subscription service is not available on web.');
      return;
    }

    if (!Platform.isIOS) {
      debugPrint('Subscription service only supports iOS.');
      return;
    }
    
    // Check if in-app purchases are available
    final bool isAvailable = await _inAppPurchase.isAvailable();
    if (!isAvailable) {
      print('In-app purchases not available');
      return;
    }
    
    // Load products
    await _loadProducts();
    
    // Listen to purchase updates
    _subscription = _inAppPurchase.purchaseStream.listen(
      _handlePurchaseUpdates,
      onDone: () => print('Purchase stream done'),
      onError: (error) => print('Purchase stream error: $error'),
    );
    
    // Restore previous purchases
    await _restorePurchases();
    
    // Load subscription status from local storage
    await _loadSubscriptionStatus();
    
    // Load chat usage from local storage
    await _loadChatUsage();
  }
  
  Future<void> _loadProducts() async {
    try {
      const Set<String> productIds = {_monthlyProductId};
      final ProductDetailsResponse response = await _inAppPurchase.queryProductDetails(productIds);
      
      if (response.notFoundIDs.isNotEmpty) {
        print('Products not found: ${response.notFoundIDs}');
      }
      
      _products = response.productDetails;
      print('Loaded ${_products.length} products');
    } catch (e) {
      print('Error loading products: $e');
    }
  }
  
  Future<void> _handlePurchaseUpdates(List<PurchaseDetails> purchaseDetailsList) async {
    for (final PurchaseDetails purchaseDetails in purchaseDetailsList) {
      if (purchaseDetails.status == PurchaseStatus.pending) {
        _showPendingUI();
      } else {
        if (purchaseDetails.status == PurchaseStatus.error) {
          _handleError(purchaseDetails.error!);
        } else if (purchaseDetails.status == PurchaseStatus.purchased ||
                   purchaseDetails.status == PurchaseStatus.restored) {
          await _handleSuccessfulPurchase(purchaseDetails);
        }
        
        if (purchaseDetails.pendingCompletePurchase) {
          await _inAppPurchase.completePurchase(purchaseDetails);
        }
      }
    }
  }
  
  void _showPendingUI() {
    isLoading.value = true;
    Get.snackbar(
      'Processing',
      'Processing your subscription...',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: Colors.white,
      duration: const Duration(seconds: 2),
    );
  }
  
  void _handleError(IAPError error) {
    isLoading.value = false;
    print('Purchase error: ${error.message}');
    Get.snackbar(
      'Purchase Failed',
      'Failed to process subscription. Please try again.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFFFF5722),
      colorText: Colors.white,
    );
  }
  
  Future<void> _handleSuccessfulPurchase(PurchaseDetails purchaseDetails) async {
    isLoading.value = false;
    
    if (purchaseDetails.productID == _monthlyProductId) {
      // Calculate expiry date (1 month from now)
      final expiryDate = DateTime.now().add(const Duration(days: 30));
      
      // Update subscription status
      isSubscribed.value = true;
      subscriptionStatus.value = 'Premium';
      subscriptionExpiry.value = expiryDate;
      
      // Save to local storage
      await _saveSubscriptionStatus(true, expiryDate);
      
      Get.snackbar(
        'Welcome to Premium!',
        'Your monthly subscription is now active. Enjoy unlimited oracle chat!',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF4CAF50),
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
      );
    }
  }
  
  Future<void> _saveSubscriptionStatus(bool isSubscribed, DateTime expiryDate) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_subscriptionStatusKey, isSubscribed);
    await prefs.setString(_subscriptionExpiryKey, expiryDate.toIso8601String());
  }
  
  Future<void> _loadSubscriptionStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final isSubscribedValue = prefs.getBool(_subscriptionStatusKey) ?? false;
    final expiryString = prefs.getString(_subscriptionExpiryKey);
    
    if (isSubscribedValue && expiryString != null) {
      final expiryDate = DateTime.parse(expiryString);
      
      // Check if subscription is still valid
      if (expiryDate.isAfter(DateTime.now())) {
        isSubscribed.value = true;
        subscriptionStatus.value = 'Premium';
        subscriptionExpiry.value = expiryDate;
      } else {
        // Subscription expired
        await _saveSubscriptionStatus(false, DateTime.now());
        isSubscribed.value = false;
        subscriptionStatus.value = 'Free';
        subscriptionExpiry.value = null;
      }
    }
  }
  
  Future<void> _restorePurchases() async {
    try {
      await _inAppPurchase.restorePurchases();
    } catch (e) {
      print('Error restoring purchases: $e');
    }
  }
  
  // Public methods
  Future<void> purchaseMonthlySubscription() async {
    if (_products.isEmpty) {
      Get.snackbar(
        'Error',
        'Subscription products not available. Please try again later.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
      return;
    }
    
    final ProductDetails productDetails = _products.firstWhere(
      (product) => product.id == _monthlyProductId,
    );
    
    isLoading.value = true;
    
    try {
      final PurchaseParam purchaseParam = PurchaseParam(productDetails: productDetails);
      await _inAppPurchase.buyNonConsumable(purchaseParam: purchaseParam);
    } catch (e) {
      isLoading.value = false;
      print('Error purchasing subscription: $e');
      Get.snackbar(
        'Purchase Failed',
        'Failed to start subscription purchase. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    }
  }
  
  // Chat usage tracking methods
  Future<void> _loadChatUsage() async {
    final prefs = await SharedPreferences.getInstance();
    final usageCount = prefs.getInt(_chatUsageKey) ?? 0;
    final usageDateString = prefs.getString(_chatUsageDateKey);
    
    chatUsageCount.value = usageCount;
    
    if (usageDateString != null) {
      lastChatUsageDate.value = DateTime.parse(usageDateString);
      
      // Reset usage count if it's a new day
      final now = DateTime.now();
      final lastUsage = lastChatUsageDate.value!;
      
      if (now.day != lastUsage.day || 
          now.month != lastUsage.month || 
          now.year != lastUsage.year) {
        // New day, reset usage count
        chatUsageCount.value = 0;
        await _saveChatUsage(0, now);
      }
    }
  }
  
  Future<void> _saveChatUsage(int count, DateTime date) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_chatUsageKey, count);
    await prefs.setString(_chatUsageDateKey, date.toIso8601String());
  }
  
  Future<bool> canUseChat() async {
    // Always allow chat usage (unlimited)
    return true;
  }
  
  Future<void> incrementChatUsage() async {
    if (!isSubscribed.value) {
      final newCount = chatUsageCount.value + 1;
      final now = DateTime.now();
      
      chatUsageCount.value = newCount;
      lastChatUsageDate.value = now;
      
      await _saveChatUsage(newCount, now);
    }
  }
  
  int get remainingFreeChats {
    return -1; // Unlimited
  }
  
  bool get hasReachedChatLimit {
    return false;
  }
  
  // Getters for profile controller compatibility
  bool get isPremium => isSubscribed.value;
  
  String get currentStatus => subscriptionStatus.value;
  
  String getFormattedExpiryDate() {
    if (subscriptionExpiry.value == null) {
      return 'No active subscription';
    }
    
    final expiry = subscriptionExpiry.value!;
    final now = DateTime.now();
    final difference = expiry.difference(now);
    
    if (difference.isNegative) {
      return 'Expired';
    }
    
    final days = difference.inDays;
    if (days == 0) {
      return 'Expires today';
    } else if (days == 1) {
      return 'Expires tomorrow';
    } else {
      return 'Expires in $days days';
    }
  }
  
  // Method for testing - reset chat usage
  Future<void> resetChatUsageForTesting() async {
    chatUsageCount.value = 0;
    lastChatUsageDate.value = null;
    await _saveChatUsage(0, DateTime.now());
  }

  Future<void> restorePurchases() async {
    isLoading.value = true;
    
    try {
      await _inAppPurchase.restorePurchases();
      
      // Wait a moment for the restore to complete
      await Future.delayed(const Duration(seconds: 2));
      
      if (isSubscribed.value) {
        Get.snackbar(
          'Purchases Restored',
          'Your premium subscription has been restored! Enjoy unlimited oracle chat!',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF4CAF50),
          colorText: Colors.white,
        );
      } else {
        Get.snackbar(
          'No Purchases Found',
          'No active subscriptions found to restore.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFFF9800),
          colorText: Colors.white,
        );
      }
    } catch (e) {
      print('Error restoring purchases: $e');
      Get.snackbar(
        'Restore Failed',
        'Failed to restore purchases. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }
}
