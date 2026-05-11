import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../services/iap_service.dart';
import '../services/subscription_manager.dart';

class PaywallScreen extends StatefulWidget {
  final IAPService iapService;
  final SubscriptionManager subscriptionManager;

  const PaywallScreen({
    super.key,
    required this.iapService,
    required this.subscriptionManager,
  });

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  bool _isLoading = false;
  String? _selectedProductId;

  @override
  void initState() {
    super.initState();
    widget.iapService.initialize();
  }

  Future<void> _purchaseProduct(String productId) async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _selectedProductId = productId;
    });

    try {
      await widget.iapService.purchaseSubscription(productId);
      // Success handling is done in IAPService._handlePurchaseUpdate
    } catch (e) {
      if (mounted) {
        Get.snackbar(
          'Purchase Failed',
          e.toString(),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFFF5252),
          colorText: Colors.white,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _selectedProductId = null;
        });
      }
    }
  }

  Future<void> _showWearablesComingSoon() async {
    Get.snackbar(
      'Coming Soon',
      'Wearables plan will be available with our hardware launch!',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: Colors.white,
      duration: const Duration(seconds: 3),
    );
  }

  void _handleBack() {
    if (_isLoading) {
      // Prevent closing during purchase
      Get.snackbar(
        'Processing',
        'Please wait while we process your purchase...',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF8B5CF6),
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
      return;
    }
    Get.back();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        if (_isLoading) {
          _handleBack();
          return false;
        }
        return true;
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0E27),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: _handleBack,
          ),
          title: const Text(
            'Upgrade Your Recovery',
            style: TextStyle(color: Colors.white),
          ),
        ),
        body: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Header
                  const Icon(Icons.stars, size: 64, color: Color(0xFF8B5CF6)),
                  const SizedBox(height: 16),
                  const Text(
                    'Choose Your Plan',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Unlock the full power of Celion AI',
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                  const SizedBox(height: 32),

                  // Premium Monthly
                  _buildPricingCard(
                    title: 'Premium Monthly',
                    price: '\$29.99',
                    period: 'per month',
                    features: [
                      '20 Celion conversations daily',
                      'All 12 Steps unlocked',
                      'Premium meditation library',
                      'Advanced recovery insights',
                      'Dating profile boosts',
                    ],
                    productId: IAPConfig.premiumMonthly,
                    isRecommended: false,
                  ),

                  const SizedBox(height: 16),

                  // Premium Yearly (Best Value)
                  _buildPricingCard(
                    title: 'Premium Yearly',
                    price: '\$299',
                    period: 'per year',
                    savings: '2 months free!',
                    features: [
                      '20 Celion conversations daily',
                      'All 12 Steps unlocked',
                      'Premium meditation library',
                      'Advanced recovery insights',
                      'Dating profile boosts',
                    ],
                    productId: IAPConfig.premiumYearly,
                    isRecommended: true,
                    badge: 'BEST VALUE',
                  ),

                  const SizedBox(height: 16),

                  // Premium One-Time Year
                  _buildPricingCard(
                    title: 'Premium Year',
                    price: '\$499',
                    period: 'one-time payment',
                    subtitle: 'Full year of Premium access',
                    features: [
                      '20 Celion conversations daily',
                      'All 12 Steps unlocked',
                      'Premium meditation library',
                      'Advanced recovery insights',
                      'Dating profile boosts',
                      'No recurring charges',
                    ],
                    productId: IAPConfig.premiumYearlyOnetime,
                    isRecommended: false,
                  ),

                  const SizedBox(height: 16),

                  // Wearables (Coming Soon)
                  _buildPricingCard(
                    title: 'Wearables',
                    price: 'Coming Soon',
                    period: '',
                    subtitle: 'Clinical-Level Protection',
                    features: [
                      'Everything in Premium',
                      'Unlimited Celion AI access',
                      'Real-time stress detection',
                      'Relapse risk alerts',
                      'Biometric pattern tracking',
                    ],
                    productId: null,
                    isRecommended: false,
                    isComingSoon: true,
                  ),

                  const SizedBox(height: 24),

                  // Restore Purchases Button
                  TextButton(
                    onPressed: _isLoading
                        ? null
                        : () => widget.iapService.restorePurchases(),
                    child: const Text(
                      'Restore Purchases',
                      style: TextStyle(
                        color: Color(0xFF8B5CF6),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  const SizedBox(height: 100),
                ],
              ),
            ),

            // Loading Overlay
            if (_isLoading)
              Container(
                color: Colors.black54,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(color: Color(0xFF8B5CF6)),
                      const SizedBox(height: 16),
                      Text(
                        _selectedProductId != null
                            ? 'Processing purchase...'
                            : 'Loading...',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPricingCard({
    required String title,
    required String price,
    required String period,
    required List<String> features,
    String? productId,
    String? subtitle,
    String? savings,
    String? badge,
    bool isRecommended = false,
    bool isComingSoon = false,
  }) {
    final bool isSelected = _selectedProductId == productId;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isComingSoon
            ? _showWearablesComingSoon
            : (productId != null && !_isLoading)
            ? () {
                print('Tapped product: $productId'); // Debug
                _purchaseProduct(productId);
              }
            : null,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          decoration: BoxDecoration(
            gradient: isRecommended
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF2D1B69), Color(0xFF1A1A1A)],
                  )
                : null,
            color: isRecommended ? null : const Color(0xFF1A1A2E),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF00FF00)
                  : isRecommended
                  ? const Color(0xFF8B5CF6)
                  : const Color(0xFF8B5CF6).withOpacity(0.3),
              width: isSelected ? 3 : (isRecommended ? 2 : 1),
            ),
            boxShadow: [
              if (isRecommended)
                BoxShadow(
                  color: const Color(0xFF8B5CF6).withOpacity(0.3),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
            ],
          ),
          child: Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              subtitle,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.7),
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (badge != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF8B5CF6),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          badge,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 16),

                // Price
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      price,
                      style: TextStyle(
                        color: isComingSoon ? Colors.white70 : Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (period.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          period,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.7),
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),

                if (savings != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4ADE80).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFF4ADE80),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      savings,
                      style: const TextStyle(
                        color: Color(0xFF4ADE80),
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 20),

                // Features List
                ...features.map(
                  (feature) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: isComingSoon
                              ? Colors.white38
                              : const Color(0xFF4ADE80),
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            feature,
                            style: TextStyle(
                              color: isComingSoon
                                  ? Colors.white.withOpacity(0.5)
                                  : Colors.white.withOpacity(0.9),
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // CTA Button
                if (!isComingSoon)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF00FF00).withOpacity(0.2)
                          : isRecommended
                          ? const Color(0xFF8B5CF6)
                          : const Color(0xFF8B5CF6).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      isSelected ? 'Processing...' : 'Subscribe Now',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
