import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/iap_service.dart';
import '../services/subscription_manager.dart';

class PaywallScreen extends StatefulWidget {
  final IAPService iapService;
  final SubscriptionManager subscriptionManager;
  final int initialCard;

  const PaywallScreen({
    super.key,
    required this.iapService,
    required this.subscriptionManager,
    this.initialCard = 1,
  });

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen>
    with TickerProviderStateMixin {
  bool _isLoading = false;
  bool _isInitializing = true;
  String? _selectedProductId;

  late int _activeCard;
  BillingMode _billingMode = BillingMode.monthly;
  late final PageController _pageController;
  late final AnimationController _bgController;
  final List<Particle> _particles = [];

  @override
  void initState() {
    super.initState();
    _activeCard = widget.initialCard;
    _pageController = PageController(initialPage: widget.initialCard, viewportFraction: 0.85);
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 30),
    )..repeat();
    _initParticles();
    _initializeIAP();
  }

  void _initParticles() {
    for (int i = 0; i < 65; i++) {
      _particles.add(Particle());
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _bgController.dispose();
    super.dispose();
  }

  Future<void> _initializeIAP() async {
    setState(() => _isInitializing = true);
    try {
      await widget.iapService.initialize();
      await widget.iapService.loadProducts();
      if (widget.iapService.products.isEmpty && mounted) {
        Get.snackbar(
          'Store Not Available',
          'Unable to load products. Please check your connection and try again.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFFF9800),
          colorText: Colors.white,
          duration: const Duration(seconds: 4),
        );
      }
    } catch (e) {
      if (mounted) {
        Get.snackbar(
          'Initialization Error',
          'Could not connect to the store: $e',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFFF5252),
          colorText: Colors.white,
          duration: const Duration(seconds: 4),
        );
      }
    } finally {
      if (mounted) setState(() => _isInitializing = false);
    }
  }

  Future<void> _purchaseProduct(String productId) async {
    if (_isLoading) return;
    final product = widget.iapService.getProduct(productId);
    if (product == null) {
      Get.snackbar(
        'Product Not Available',
        'This subscription option is not currently available. Please try again later.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF9800),
        colorText: Colors.white,
      );
      return;
    }
    setState(() {
      _isLoading = true;
      _selectedProductId = productId;
    });
    try {
      await widget.iapService.purchaseSubscription(productId);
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

  void _showWearablesComingSoon() {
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
    Navigator.of(context).pop();
  }

  String? _getProductPrice(String productId) {
    return widget.iapService.getProduct(productId)?.price;
  }

  String _premiumProductIdForMode(BillingMode mode) {
    switch (mode) {
      case BillingMode.monthly:
        return IAPConfig.premiumMonthly;
      case BillingMode.yearly:
        return IAPConfig.premiumYearly;
      case BillingMode.onetime:
        return IAPConfig.premiumYearlyOnetime;
    }
  }

  String? _wearablesProductIdForMode(BillingMode mode) {
    switch (mode) {
      case BillingMode.monthly:
        return IAPConfig.wearablesMonthly;
      case BillingMode.yearly:
        return IAPConfig.wearablesYearly;
      case BillingMode.onetime:
        return null;
    }
  }

  void _onMainCtaPressed() {
    if (_isLoading || _isInitializing) return;
    if (_activeCard == 0) {
      _handleBack();
      return;
    }
    if (_activeCard == 1) {
      _purchaseProduct(_premiumProductIdForMode(_billingMode));
      return;
    }
    final wearablesId = _wearablesProductIdForMode(_billingMode);
    if (wearablesId == null || widget.iapService.getProduct(wearablesId) == null) {
      _showWearablesComingSoon();
      return;
    }
    _purchaseProduct(wearablesId);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isLoading,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isLoading) _handleBack();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF07030F),
        body: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: Opacity(
                  opacity: 0.32,
                  child: _PaywallBackgroundImage(),
                ),
              ),
            ),
            Positioned.fill(
              child: CustomPaint(
                painter: ParticlesPainter(_particles, repaint: _bgController),
              ),
            ),
            SafeArea(
              child: _isInitializing
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(color: Color(0xFF8B5CF6)),
                          SizedBox(height: 16),
                          Text('Loading plans...', style: TextStyle(color: Colors.white)),
                        ],
                      ),
                    )
                  : SingleChildScrollView(
                      child: Column(
                        children: [
                          const SizedBox(height: 14),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Row(
                              children: [
                                IconButton(
                                  onPressed: _handleBack,
                                  icon: const Icon(
                                    Icons.arrow_back,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                const Text(
                                  'Upgrade Your Recovery',
                                  style: TextStyle(
                                    color: Color(0xFFF0E9FF),
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildLogo(),
                          const SizedBox(height: 18),
                          _buildHeader(),
                          const SizedBox(height: 8),
                          _buildSubtitle(),
                          const SizedBox(height: 22),
                          _buildBillingToggle(),
                          const SizedBox(height: 30),
                          _buildCarousel(),
                          const SizedBox(height: 26),
                          _buildDots(),
                          const SizedBox(height: 28),
                          _buildBottomSection(),
                          const SizedBox(height: 48),
                        ],
                      ),
                    ),
            ),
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

  Widget _buildLogo() {
    return SizedBox(
      height: 44,
      width: 180,
      child: Image.asset(
        'assets/images/newlogo1.png',
        fit: BoxFit.contain,
        errorBuilder: (context, _, __) => const Center(
          child: Text(
            'SOBER SYNQ',
            style: TextStyle(
              fontSize: 18,
              letterSpacing: 1.2,
              color: Color(0xFFC4A8FF),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return const Text(
      'Rebuild Your Life\nwith Precision.',
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 36,
        fontWeight: FontWeight.w600,
        color: Color(0xFFF0E9FF),
        height: 1.12,
      ),
    );
  }

  Widget _buildSubtitle() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 24),
      child: Text(
        'AI-powered recovery, real accountability, and measurable transformation.',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 12.5,
          color: Color(0xFFA88FD4),
          height: 1.65,
          fontWeight: FontWeight.w300,
        ),
      ),
    );
  }

  Widget _buildBillingToggle() {
    final bool groupEnabled = _activeCard != 0 && !_isLoading;
    final bool lifetimeEnabled = groupEnabled && _activeCard != 2;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: groupEnabled ? 0.08 : 0.04),
        border: Border.all(color: const Color(0xFFA754FA).withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildToggleButton(
            'Monthly',
            BillingMode.monthly,
            enabled: groupEnabled,
          ),
          const SizedBox(width: 3),
          _buildToggleButton(
            'Yearly',
            BillingMode.yearly,
            enabled: groupEnabled,
          ),
          const SizedBox(width: 3),
          _buildToggleButton(
            'Lifetime',
            BillingMode.onetime,
            enabled: lifetimeEnabled,
          ),
        ],
      ),
    );
  }

  Widget _buildToggleButton(
    String label,
    BillingMode mode, {
    required bool enabled,
  }) {
    final isActive = _billingMode == mode;
    final bool canTap = enabled && !isActive;
    return GestureDetector(
      onTap: canTap ? () => setState(() => _billingMode = mode) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: isActive
              ? (enabled
                    ? const Color(0xFF7C3AED)
                    : const Color(0xFF7C3AED).withValues(alpha: 0.35))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
          boxShadow: isActive && enabled
              ? [
                  BoxShadow(
                    color: const Color(0xFF7C3AED).withValues(alpha: 0.6),
                    blurRadius: 16,
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: !enabled
                ? const Color(0xFF7C7493)
                : (isActive ? Colors.white : const Color(0xFFC4B0E8)),
            letterSpacing: 0.3,
          ),
        ),
      ),
    );
  }

  Widget _buildCarousel() {
    return SizedBox(
      height: 500,
      child: PageView.builder(
        controller: _pageController,
        onPageChanged: (index) => setState(() => _activeCard = index),
        itemCount: 3,
        itemBuilder: (context, index) {
          return AnimatedBuilder(
            animation: _pageController,
            builder: (context, child) {
              double value = 1.0;
              if (_pageController.position.haveDimensions) {
                value = _pageController.page! - index;
                value = (1 - (value.abs() * 0.13)).clamp(0.87, 1.0);
              }
              return Center(
                child: SizedBox(
                  height: Curves.easeOut.transform(value) * 480,
                  child: child,
                ),
              );
            },
            child: _buildPricingCard(index),
          );
        },
      ),
    );
  }

  Widget _buildPricingCard(int index) {
    final isActive = _activeCard == index;
    final data = _cardData(index);
    final productId = data.productId;
    final isAvailable = data.isPurchasable && productId != null && widget.iapService.getProduct(productId) != null;
    final isSelected = _selectedProductId == productId;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 360),
      opacity: isActive ? 1.0 : 0.5,
      child: Transform.translate(
        offset: Offset(0, isActive ? 0 : 24),
        child: Container(
          width: 245,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          decoration: BoxDecoration(
            color: data.bgColor,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: isSelected ? const Color(0xFFB7FF94) : data.borderColor,
              width: isSelected ? 2 : data.borderWidth,
            ),
            boxShadow: isActive
                ? [BoxShadow(color: data.glowColor, blurRadius: 40, spreadRadius: 0)]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildBadge(data.badgeText, data.badgeBg, data.badgeColor, data.badgeBorder),
              const SizedBox(height: 12),
              Text(
                data.tierName,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFEDE9FF),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    data.price,
                    style: const TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      height: 1,
                    ),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    data.period,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFFB09DD4),
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              SizedBox(
                height: 30,
                child: Text(
                  data.altText,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: Color(0xFF8A74B8),
                    height: 1.55,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Container(height: 0.5, color: Colors.white.withValues(alpha: 0.09)),
              const SizedBox(height: 10),
              ...data.features.map(
                (feat) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 14,
                        height: 14,
                        margin: const EdgeInsets.only(top: 1),
                        decoration: BoxDecoration(
                          color: data.dotBg,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Center(
                          child: Text(
                            '✓',
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w700,
                              color: data.dotColor,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          feat,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: data.featColor,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading
                      ? null
                      : () {
                          if (!data.isPurchasable) {
                            _handleBack();
                            return;
                          }
                          if (productId == null) {
                            _showWearablesComingSoon();
                            return;
                          }
                          if (!isAvailable) {
                            Get.snackbar(
                              'Not Available',
                              'This plan is not currently available',
                              snackPosition: SnackPosition.BOTTOM,
                              backgroundColor: const Color(0xFFFF9800),
                              colorText: Colors.white,
                            );
                            return;
                          }
                          _purchaseProduct(productId);
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: data.btnBg,
                    foregroundColor: data.btnFg,
                    disabledBackgroundColor: data.btnBg.withValues(alpha: 0.55),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: data.btnBorder),
                    ),
                    elevation: data.btnElevation,
                  ),
                  child: Text(
                    isSelected ? 'Processing...' : (isAvailable || !data.isPurchasable ? data.btnText : 'Not Available'),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  _TierData _cardData(int index) {
    switch (index) {
      case 0:
        return _freeTierData;
      case 1:
        return _premiumTierData(_billingMode);
      case 2:
        return _wearablesTierData(_billingMode);
      default:
        return _premiumTierData(_billingMode);
    }
  }

  Widget _buildBadge(String text, Color bg, Color textColor, Color borderColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor, width: 0.5),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildDots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (index) {
        final isActive = _activeCard == index;
        return GestureDetector(
          onTap: () {
            _pageController.animateToPage(
              index,
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOut,
            );
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 320),
            width: isActive ? 22 : 5,
            height: 5,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: isActive
                  ? const Color(0xFF9333EA)
                  : const Color(0xFF9333EA).withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildBottomSection() {
    const labels = ['Start Free', 'Upgrade to Premium', 'Unlock Wearables'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const Text(
            "Your recovery doesn't wait. Neither should you.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: Color(0xFFC4B0E8),
              fontWeight: FontWeight.w300,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _onMainCtaPressed,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: const Color(0xFF6D28D9),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 8,
                shadowColor: const Color(0xFF9333EA).withValues(alpha: 0.45),
              ),
              child: Text(
                _isLoading ? 'Processing...' : labels[_activeCard],
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextButton(
            onPressed: _isLoading ? null : () => widget.iapService.restorePurchases(),
            child: const Text(
              'Restore Purchase',
              style: TextStyle(
                fontSize: 12.5,
                color: Color(0xFF9B87C8),
                decoration: TextDecoration.underline,
                decorationColor: Color(0xFF9B87C8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  _TierData get _freeTierData => const _TierData(
        badgeText: 'FREE',
        badgeBg: Color(0x336366F1),
        badgeColor: Color(0xFFA5B4FC),
        badgeBorder: Color(0x666366F1),
        tierName: 'Free',
        price: '\$0',
        period: 'forever',
        altText: 'Start your recovery journey today',
        features: [
          'Limited daily AI conversations',
          'Basic recovery tracking',
          'Access to core features',
          'Intro to 12-step framework',
        ],
        bgColor: Color(0xF2100A20),
        borderColor: Color(0x667864D2),
        borderWidth: 1,
        glowColor: Color(0x406366F1),
        dotBg: Color(0x406366F1),
        dotColor: Color(0xFF818CF8),
        featColor: Color(0xFFC4C0F0),
        btnBg: Color(0x336366F1),
        btnFg: Color(0xFFA5B4FC),
        btnBorder: Color(0x596366F1),
        btnElevation: 0,
        btnText: 'Start Free',
        isPurchasable: false,
      );

  _TierData _premiumTierData(BillingMode mode) {
    String price = '\$29.99';
    String period = '/month';
    String alt = 'Also: \$299/year or \$499 one-time';
    String productId = IAPConfig.premiumMonthly;
    if (mode == BillingMode.yearly) {
      price = _getProductPrice(IAPConfig.premiumYearly) ?? '\$299';
      period = '/year';
      alt = 'Save \$60 · 2 months free';
      productId = IAPConfig.premiumYearly;
    } else if (mode == BillingMode.onetime) {
      price = _getProductPrice(IAPConfig.premiumYearlyOnetime) ?? '\$499';
      period = 'one-time';
      alt = 'Full 1-year access, no renewal';
      productId = IAPConfig.premiumYearlyOnetime;
    } else {
      price = _getProductPrice(IAPConfig.premiumMonthly) ?? '\$29.99';
    }

    return _TierData(
      badgeText: '★ MOST POPULAR',
      badgeBg: const Color(0x33A754FA),
      badgeColor: const Color(0xFFE0B8FF),
      badgeBorder: const Color(0x80A754FA),
      tierName: 'Premium',
      price: price,
      period: period,
      altText: alt,
      features: const [
        'Daily AI recovery guidance',
        'Full 12-step structured system',
        'Premium meditation & reset library',
        'Advanced insights & tracking',
        'Identity rebuilding tools',
      ],
      bgColor: const Color(0xF814082A),
      borderColor: const Color(0xCCA754FA),
      borderWidth: 1.5,
      glowColor: const Color(0x66A754FA),
      dotBg: const Color(0x40A754FA),
      dotColor: const Color(0xFFC084FC),
      featColor: const Color(0xFFD8C4FF),
      btnBg: const Color(0xFF7C3AED),
      btnFg: Colors.white,
      btnBorder: const Color(0xFF7C3AED),
      btnElevation: 4,
      btnText: 'Upgrade to Premium',
      productId: productId,
      isPurchasable: true,
    );
  }

  _TierData _wearablesTierData(BillingMode mode) {
    String price = '\$129';
    String period = '/month';
    String alt = 'Or \$999/year — save \$549';
    String? productId = IAPConfig.wearablesMonthly;
    if (mode == BillingMode.yearly) {
      price = _getProductPrice(IAPConfig.wearablesYearly) ?? '\$999';
      period = '/year';
      alt = 'Save \$549 vs monthly billing';
      productId = IAPConfig.wearablesYearly;
    } else if (mode == BillingMode.onetime) {
      price = '\$999';
      period = '/year';
      alt = 'Wearables requires yearly plan';
      productId = null;
    } else {
      price = _getProductPrice(IAPConfig.wearablesMonthly) ?? '\$129';
    }

    return _TierData(
      badgeText: '◆ MOST ADVANCED',
      badgeBg: const Color(0x2ED97706),
      badgeColor: const Color(0xFFFCD34D),
      badgeBorder: const Color(0x66D97706),
      tierName: 'Wearables',
      price: price,
      period: period,
      altText: alt,
      features: const [
        'Everything in Premium',
        'Wearable device integration',
        'Trigger detection + AI intervention',
        'Stress & relapse risk monitoring',
      ],
      bgColor: const Color(0xF8140C04),
      borderColor: const Color(0x8CD97706),
      borderWidth: 1,
      glowColor: const Color(0x4DD97706),
      dotBg: const Color(0x38D97706),
      dotColor: const Color(0xFFF59E0B),
      featColor: const Color(0xFFF0D898),
      btnBg: const Color(0xFF92400E),
      btnFg: Colors.white,
      btnBorder: const Color(0xFF92400E),
      btnElevation: 4,
      btnText: productId == null ? 'Coming Soon' : 'Unlock Wearables',
      productId: productId,
      isPurchasable: true,
    );
  }
}

enum BillingMode { monthly, yearly, onetime }

class Particle {
  static final math.Random _rand = math.Random();
  double x = _rand.nextDouble();
  double y = _rand.nextDouble();
  double r = _rand.nextDouble() * 1.2 + 0.3;
  double dx = (_rand.nextDouble() - 0.5) * 0.0022;
  double dy = (_rand.nextDouble() - 0.5) * 0.001;
  double a = _rand.nextDouble() * 0.35 + 0.08;

  void update() {
    x += dx;
    y += dy;
    if (x < 0) x = 1;
    if (x > 1) x = 0;
    if (y < 0) y = 1;
    if (y > 1) y = 0;
  }
}

class ParticlesPainter extends CustomPainter {
  final List<Particle> particles;

  ParticlesPainter(this.particles, {super.repaint});

  @override
  void paint(Canvas canvas, Size size) {
    final gradient1 = RadialGradient(
      center: const Alignment(-0.1, -0.5),
      radius: 0.6,
      colors: [
        const Color(0xFF5A14B4).withValues(alpha: 0.2),
        Colors.transparent,
      ],
    );
    final gradient2 = RadialGradient(
      center: const Alignment(0.7, 0.6),
      radius: 0.4,
      colors: [
        const Color(0xFF823205).withValues(alpha: 0.1),
        Colors.transparent,
      ],
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..shader = gradient1.createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..shader = gradient2.createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    for (final p in particles) {
      p.update();
      final paint = Paint()
        ..color = const Color(0xFFA05AFF).withValues(alpha: p.a)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(p.x * size.width, p.y * size.height), p.r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _TierData {
  final String badgeText;
  final Color badgeBg;
  final Color badgeColor;
  final Color badgeBorder;
  final String tierName;
  final String price;
  final String period;
  final String altText;
  final List<String> features;
  final Color bgColor;
  final Color borderColor;
  final double borderWidth;
  final Color glowColor;
  final Color dotBg;
  final Color dotColor;
  final Color featColor;
  final Color btnBg;
  final Color btnFg;
  final Color btnBorder;
  final double btnElevation;
  final String btnText;
  final String? productId;
  final bool isPurchasable;

  const _TierData({
    required this.badgeText,
    required this.badgeBg,
    required this.badgeColor,
    required this.badgeBorder,
    required this.tierName,
    required this.price,
    required this.period,
    required this.altText,
    required this.features,
    required this.bgColor,
    required this.borderColor,
    required this.borderWidth,
    required this.glowColor,
    required this.dotBg,
    required this.dotColor,
    required this.featColor,
    required this.btnBg,
    required this.btnFg,
    required this.btnBorder,
    required this.btnElevation,
    required this.btnText,
    this.productId,
    required this.isPurchasable,
  });
}

class _PaywallBackgroundImage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/Paywall_background.png',
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Image.asset(
        // Fallback for filename typo variants that may exist in assets.
        'assets/images/Paywall_backgrouund.png',
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      ),
    );
  }
}
