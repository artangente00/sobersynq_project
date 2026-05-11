import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import 'package:sober_synq/core/models/wearable_models.dart';
import 'package:sober_synq/core/theme/app_theme.dart';
import 'package:sober_synq/routes/app_routes.dart';
import '../controllers/wearables_controller.dart';

// On Android the native health platform is Health Connect, not HealthKit.
bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

class WearablesOnboardingPage extends StatefulWidget {
  const WearablesOnboardingPage({super.key});

  @override
  State<WearablesOnboardingPage> createState() =>
      _WearablesOnboardingPageState();
}

class _WearablesOnboardingPageState extends State<WearablesOnboardingPage> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  late final WearablesController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = Get.isRegistered<WearablesController>()
        ? Get.find<WearablesController>()
        : Get.put(WearablesController());
  }

  // Always reads the selection observable so Obx maintains a subscription
  // on every page (avoids "improper use of GetX" warning on pages 0 & 3).
  bool _canProceed() {
    final hasSelection = _ctrl.selectedDevicesForOnboarding.isNotEmpty;
    switch (_currentPage) {
      case 1:
        return hasSelection;
      case 2:
        return _ctrl.selectedDevicesForOnboarding.any(
          (d) => _isDeviceConnected(_ctrl, d),
        );
      default:
        return true;
    }
  }

  String _ctaLabel() {
    switch (_currentPage) {
      case 0:
        return 'Get Started';
      case 3:
        return 'Go to Dashboard';
      default:
        return 'Continue';
    }
  }

  void _nextPage() {
    if (_currentPage < 3) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _ctrl.completeOnboarding();
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _showExitConfirmation() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            Text('Skip setup?', style: AppTheme.headlineLarge),
            const SizedBox(height: 8),
            Text(
              'You can always connect a wearable later from the Connect Wearables screen.',
              textAlign: TextAlign.center,
              style: AppTheme.bodySmall.copyWith(
                color: AppTheme.muted,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.textPrimary,
                      side: const BorderSide(color: AppTheme.divider),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Stay'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.surface,
                      foregroundColor: AppTheme.muted,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                      side: const BorderSide(color: AppTheme.divider),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      _ctrl.skipOnboarding();
                      // Pop the bottom sheet, OnboardingPage, and WearablesScreen
                      // in one shot. This avoids re-triggering WearablesScreen's
                      // initState (which calls recheckConnections → redirect loop).
                      Navigator.of(context, rootNavigator: true).popUntil((route) {
                        final name = route.settings.name;
                        if (name == null) return false;
                        return name != AppRoutes.wearables &&
                            name != AppRoutes.wearablesOnboarding;
                      });
                    },
                    child: const Text('Skip for Now'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (didPop) return;
        if (_currentPage > 0) {
          _previousPage();
        } else {
          _showExitConfirmation();
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.midnight,
        body: SafeArea(
          child: Column(
            children: [
              // ─── Progress bar ───
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 48,
                      child: IconButton(
                        icon: Icon(
                          _currentPage > 0
                              ? Icons.arrow_back_ios_rounded
                              : Icons.close,
                          size: 18,
                          color: AppTheme.muted,
                        ),
                        onPressed: _currentPage > 0
                            ? _previousPage
                            : _showExitConfirmation,
                      ),
                    ),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(4, (i) {
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width: 56,
                            height: 4,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              color: i < _currentPage
                                  ? AppTheme.teal
                                  : i == _currentPage
                                  ? AppTheme.teal.withOpacity(0.5)
                                  : AppTheme.divider,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),

              // ─── Pages ───
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (p) => setState(() => _currentPage = p),
                  children: [
                    _WelcomeStep(),
                    _ChooseDeviceStep(ctrl: _ctrl),
                    _ConnectStep(ctrl: _ctrl),
                    _AllSetStep(ctrl: _ctrl),
                  ],
                ),
              ),

              // ─── Bottom CTA ───
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_currentPage == 2)
                      Obx(() {
                        final anyConnected = _ctrl.selectedDevicesForOnboarding
                            .any((d) => _isDeviceConnected(_ctrl, d));
                        return anyConnected
                            ? const SizedBox.shrink()
                            : TextButton(
                                onPressed: _ctrl.completeOnboarding,
                                child: Text(
                                  'Skip remaining devices',
                                  style: AppTheme.bodySmall.copyWith(
                                    color: AppTheme.muted,
                                  ),
                                ),
                              );
                      }),
                    const SizedBox(height: 8),
                    Obx(() {
                      final enabled = _canProceed();
                      return SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: enabled
                                ? AppTheme.teal
                                : AppTheme.teal.withOpacity(0.3),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: enabled ? _nextPage : null,
                          child: Text(
                            _ctaLabel(),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Helper functions ─────────────────────────────────────────────────────────

bool _isDeviceConnected(WearablesController c, WearableDevice d) {
  switch (d) {
    case WearableDevice.appleWatch:
    case WearableDevice.androidWear:
      return c.healthKitConnected.value;
    case WearableDevice.fitbit:
      return c.fitbitConnected.value;
    case WearableDevice.ouraRing:
      return c.ouraConnected.value;
    default:
      return false;
  }
}

bool _isDeviceConfigured(WearablesController c, WearableDevice d) {
  switch (d) {
    case WearableDevice.fitbit:
      return c.fitbitIsConfigured;
    case WearableDevice.ouraRing:
      return c.ouraIsConfigured;
    default:
      return true;
  }
}

void _doConnect(WearablesController c, WearableDevice d) {
  switch (d) {
    case WearableDevice.appleWatch:
    case WearableDevice.androidWear:
      c.connectHealthKit();
      break;
    case WearableDevice.fitbit:
      c.connectFitbit();
      break;
    case WearableDevice.ouraRing:
      c.connectOura();
      break;
    default:
      break;
  }
}

String _deviceLabel(WearableDevice d) {
  switch (d) {
    case WearableDevice.appleWatch:
      return 'Apple Watch / HealthKit';
    case WearableDevice.androidWear:
      return 'Google Health Connect';
    case WearableDevice.fitbit:
      return 'Fitbit';
    case WearableDevice.ouraRing:
      return 'Oura Ring';
    default:
      return '';
  }
}

String _deviceEmoji(WearableDevice d) {
  switch (d) {
    case WearableDevice.appleWatch:
      return '⌚';
    case WearableDevice.androidWear:
      return '🩺';
    case WearableDevice.fitbit:
      return '📊';
    case WearableDevice.ouraRing:
      return '💍';
    default:
      return '📱';
  }
}

String _deviceSubtitle(WearableDevice d) {
  switch (d) {
    case WearableDevice.appleWatch:
      return 'Heart rate, HRV, sleep, steps, SpO₂';
    case WearableDevice.androidWear:
      return 'Heart rate, HRV, sleep, steps, SpO₂, body temp';
    case WearableDevice.fitbit:
      return 'Heart rate, sleep, stress score, skin temp';
    case WearableDevice.ouraRing:
      return 'Readiness, HRV, sleep score, SpO₂, body temp';
    default:
      return '';
  }
}

// ─── Step 0: Welcome ──────────────────────────────────────────────────────────

class _WelcomeStep extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 24, 32, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 24),
          Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppTheme.teal.withOpacity(0.2),
                      Colors.transparent,
                    ],
                  ),
                  border: Border.all(
                    color: AppTheme.teal.withOpacity(0.3),
                    width: 1.5,
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: const [
                    Positioned(
                      top: 22,
                      left: 22,
                      child: Icon(
                        Icons.watch_rounded,
                        color: AppTheme.teal,
                        size: 30,
                      ),
                    ),
                    Positioned(
                      bottom: 22,
                      right: 20,
                      child: Icon(
                        Icons.favorite_outline_rounded,
                        color: AppTheme.teal,
                        size: 26,
                      ),
                    ),
                    Positioned(
                      bottom: 24,
                      left: 22,
                      child: Icon(
                        Icons.bedtime_outlined,
                        color: AppTheme.teal,
                        size: 24,
                      ),
                    ),
                  ],
                ),
              )
              .animate()
              .fadeIn(duration: 600.ms)
              .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1)),
          const SizedBox(height: 32),
          const Text(
            'Your body tells\nthe story',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
              fontFamily: 'Inter',
              height: 1.2,
            ),
          ).animate(delay: 200.ms).fadeIn().slideX(begin: 0.05, end: 0),
          const SizedBox(height: 16),
          Text(
            'Celion analyzes your biometric patterns to detect pre-relapse signals 48–72 hours before they surface — giving you time to act.',
            textAlign: TextAlign.center,
            style: AppTheme.bodySmall.copyWith(
              height: 1.7,
              fontSize: 14,
              color: AppTheme.muted,
            ),
          ).animate(delay: 350.ms).fadeIn(),
          const SizedBox(height: 40),
          _FeaturePill(
            icon: Icons.monitor_heart_outlined,
            label: 'HRV & heart rate patterns',
          ).animate(delay: 450.ms).fadeIn().slideX(begin: 0.05, end: 0),
          const SizedBox(height: 12),
          _FeaturePill(
            icon: Icons.bedtime_outlined,
            label: 'Sleep quality shifts',
          ).animate(delay: 530.ms).fadeIn().slideX(begin: 0.05, end: 0),
          const SizedBox(height: 12),
          _FeaturePill(
            icon: Icons.psychology_outlined,
            label: 'Stress score deviations',
          ).animate(delay: 610.ms).fadeIn().slideX(begin: 0.05, end: 0),
        ],
      ),
    );
  }
}

class _FeaturePill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FeaturePill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.teal, size: 20),
          const SizedBox(width: 12),
          Text(
            label,
            style: AppTheme.bodySmall.copyWith(
              color: AppTheme.textPrimary,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Step 1: Choose Device ────────────────────────────────────────────────────

class _ChooseDeviceStep extends StatelessWidget {
  final WearablesController ctrl;
  const _ChooseDeviceStep({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    final devices = [
      _isAndroid ? WearableDevice.androidWear : WearableDevice.appleWatch,
      WearableDevice.fitbit,
      WearableDevice.ouraRing,
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Choose your device',
            style: AppTheme.headlineLarge,
          ).animate().fadeIn(duration: 400.ms),
          const SizedBox(height: 8),
          Text(
            'Select one or more wearables to connect.',
            style: AppTheme.bodySmall.copyWith(color: AppTheme.muted),
          ).animate(delay: 100.ms).fadeIn(),
          const SizedBox(height: 16),
          Obx(() {
            final isAppleWatchSelected = ctrl.selectedDevicesForOnboarding
                .contains(WearableDevice.appleWatch);
            if (!isAppleWatchSelected) return const SizedBox.shrink();
            return Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.teal.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.teal.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: AppTheme.teal, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'SOBERSYNQ integrates with the Apple Health app to read your activity and sleep data to generate your wellness scores',
                      style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.textPrimary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn().slideX(begin: 0.05, end: 0);
          }),
          const SizedBox(height: 24),
          Obx(
            () => Column(
              children: devices.asMap().entries.map((entry) {
                final i = entry.key;
                final device = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child:
                      _DeviceSelectionCard(
                            device: device,
                            isSelected: ctrl.selectedDevicesForOnboarding
                                .contains(device),
                            onTap: () => ctrl.toggleOnboardingDevice(device),
                          )
                          .animate(delay: Duration(milliseconds: 200 + i * 80))
                          .fadeIn()
                          .slideX(begin: 0.05, end: 0),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceSelectionCard extends StatelessWidget {
  final WearableDevice device;
  final bool isSelected;
  final VoidCallback onTap;

  const _DeviceSelectionCard({
    required this.device,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.teal.withOpacity(0.1) : AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppTheme.teal : AppTheme.divider,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Text(_deviceEmoji(device), style: const TextStyle(fontSize: 32)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _deviceLabel(device),
                    style: AppTheme.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _deviceSubtitle(device),
                    style: AppTheme.bodySmall.copyWith(
                      color: AppTheme.mutedDark,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: isSelected
                  ? const Icon(
                      Icons.check_circle_rounded,
                      key: ValueKey('checked'),
                      color: AppTheme.teal,
                      size: 24,
                    )
                  : const Icon(
                      Icons.radio_button_unchecked_rounded,
                      key: ValueKey('unchecked'),
                      color: AppTheme.divider,
                      size: 24,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Step 2: Connect ──────────────────────────────────────────────────────────

class _ConnectStep extends StatelessWidget {
  final WearablesController ctrl;
  const _ConnectStep({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Connect your devices',
            style: AppTheme.headlineLarge,
          ).animate().fadeIn(duration: 400.ms),
          const SizedBox(height: 8),
          Text(
            'Tap Connect to authorize each device.',
            style: AppTheme.bodySmall.copyWith(color: AppTheme.muted),
          ).animate(delay: 100.ms).fadeIn(),
          const SizedBox(height: 32),
          Obx(() {
            final selected = ctrl.selectedDevicesForOnboarding.toList();
            return Column(
              children: selected.asMap().entries.map((entry) {
                final i = entry.key;
                final device = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child:
                      Obx(
                            () => _OnboardingConnectCard(
                              device: device,
                              isConnected: _isDeviceConnected(ctrl, device),
                              isConfigured: _isDeviceConfigured(ctrl, device),
                              onConnect: () => _doConnect(ctrl, device),
                            ),
                          )
                          .animate(delay: Duration(milliseconds: 200 + i * 80))
                          .fadeIn()
                          .slideX(begin: 0.05, end: 0),
                );
              }).toList(),
            );
          }),
        ],
      ),
    );
  }
}

class _OnboardingConnectCard extends StatelessWidget {
  final WearableDevice device;
  final bool isConnected;
  final bool isConfigured;
  final VoidCallback onConnect;

  const _OnboardingConnectCard({
    required this.device,
    required this.isConnected,
    required this.isConfigured,
    required this.onConnect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isConnected
              ? AppTheme.teal.withOpacity(0.4)
              : AppTheme.divider,
        ),
      ),
      child: Row(
        children: [
          Text(_deviceEmoji(device), style: const TextStyle(fontSize: 32)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _deviceLabel(device),
                  style: AppTheme.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                if (isConnected)
                  Row(
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        color: AppTheme.teal,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Connected',
                        style: AppTheme.bodySmall.copyWith(
                          color: AppTheme.teal,
                        ),
                      ),
                    ],
                  )
                else if (!isConfigured)
                  Text(
                    'Needs API keys to activate',
                    style: AppTheme.bodySmall.copyWith(
                      color: AppTheme.warning,
                      fontSize: 11,
                    ),
                  )
                else
                  Text(
                    'Tap to authorize',
                    style: AppTheme.bodySmall.copyWith(
                      color: AppTheme.mutedDark,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isConnected)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.teal.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.teal.withOpacity(0.3)),
              ),
              child: const Icon(
                Icons.check_rounded,
                color: AppTheme.teal,
                size: 18,
              ),
            )
          else
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: isConfigured
                    ? AppTheme.teal
                    : AppTheme.surface,
                foregroundColor: isConfigured ? Colors.white : AppTheme.muted,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
              ),
              onPressed: isConfigured ? onConnect : null,
              child: const Text('Connect', style: TextStyle(fontSize: 13)),
            ),
        ],
      ),
    );
  }
}

// ─── Step 3: All Set ──────────────────────────────────────────────────────────

class _AllSetStep extends StatelessWidget {
  final WearablesController ctrl;
  const _AllSetStep({required this.ctrl});

  String _connectedDeviceNames() {
    final names = <String>[];
    if (ctrl.healthKitConnected.value) {
      names.add(_isAndroid ? 'Google Health Connect' : 'Apple Watch');
    }
    if (ctrl.fitbitConnected.value) names.add('Fitbit');
    if (ctrl.ouraConnected.value) names.add('Oura Ring');
    if (names.isEmpty) return 'your devices';
    if (names.length == 1) return names[0];
    return '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 24, 32, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 24),
          Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.teal.withOpacity(0.12),
                  border: Border.all(
                    color: AppTheme.teal.withOpacity(0.4),
                    width: 1.5,
                  ),
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: AppTheme.teal,
                  size: 48,
                ),
              )
              .animate()
              .scale(
                begin: const Offset(0, 0),
                end: const Offset(1, 1),
                curve: Curves.elasticOut,
                duration: 600.ms,
              )
              .fadeIn(duration: 300.ms),
          const SizedBox(height: 28),
          const Text(
            "You're all set!",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
              fontFamily: 'Inter',
            ),
          ).animate(delay: 300.ms).fadeIn(),
          const SizedBox(height: 12),
          Obx(
            () => Text(
              'Celion is now monitoring signals from ${_connectedDeviceNames()}.',
              textAlign: TextAlign.center,
              style: AppTheme.bodySmall.copyWith(
                height: 1.7,
                fontSize: 14,
                color: AppTheme.muted,
              ),
            ),
          ).animate(delay: 450.ms).fadeIn(),
          const SizedBox(height: 32),
          _InfoCard(
            icon: Icons.timeline_rounded,
            title: '14-day baseline',
            body:
                'Celion builds your personal biometric baseline over 14 days. Alerts become more precise as your baseline matures.',
          ).animate(delay: 550.ms).fadeIn().slideX(begin: 0.05, end: 0),
          const SizedBox(height: 12),
          _InfoCard(
            icon: Icons.lock_outline_rounded,
            title: 'Privacy-first',
            body:
                'Only anomalous signal deviations are stored — never raw biometric streams, GPS, or journal content.',
          ).animate(delay: 650.ms).fadeIn().slideX(begin: 0.05, end: 0),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _InfoCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.teal.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppTheme.teal, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  body,
                  style: AppTheme.bodySmall.copyWith(
                    color: AppTheme.mutedDark,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
