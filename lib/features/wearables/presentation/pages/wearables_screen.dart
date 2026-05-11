import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import 'package:sober_synq/core/theme/app_theme.dart';
import 'package:sober_synq/routes/app_routes.dart';
import '../controllers/wearables_controller.dart';

class WearablesScreen extends StatefulWidget {
  const WearablesScreen({super.key});

  @override
  State<WearablesScreen> createState() => _WearablesScreenState();
}

class _WearablesScreenState extends State<WearablesScreen> {
  late final WearablesController _controller;

  @override
  void initState() {
    super.initState();
    _controller = Get.put(WearablesController());
    // Re-check connections every time this screen is shown so the wizard
    // redirect fires if still no device is connected, and the correct
    // Connected/Connect state renders immediately without user interaction.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.recheckConnections();
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    return Scaffold(
      backgroundColor: AppTheme.midnight,
      appBar: AppBar(
        backgroundColor: AppTheme.midnight,
        title: const Text('Connect Wearables', style: AppTheme.headlineMedium),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppTheme.divider),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Connect a wearable device so Celion can detect early warning signs using your biometric data.',
              style: AppTheme.bodySmall.copyWith(
                height: 1.6,
                color: AppTheme.muted,
              ),
            ).animate().fadeIn(duration: 400.ms),

            const SizedBox(height: 8),

            _RiskScoreBanner(
              controller: controller,
            ).animate(delay: 100.ms).fadeIn(),

            const SizedBox(height: 24),

            // Device cards + action buttons — hidden behind a loading guard
            // until the native connection check completes. This prevents the
            // "Connect" button flashing for a device that is already connected.
            Obx(() {
              if (!controller.isConnectionsChecked.value) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: CircularProgressIndicator(color: AppTheme.teal),
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Available Devices',
                    style: AppTheme.headlineMedium,
                  ).animate(delay: 150.ms).fadeIn(),

                  const SizedBox(height: 16),

                  // Apple Watch / HealthKit — iOS only
                  if (defaultTargetPlatform == TargetPlatform.iOS) ...[
                    _DeviceCard(
                          icon: '⌚',
                          title: 'Apple Watch / HealthKit',
                          subtitle: 'Heart rate, HRV, sleep, steps, SpO₂',
                          isConnected: controller.healthKitConnected.value,
                          isConfigured: true,
                          onConnect: controller.connectHealthKit,
                          onDisconnect: null,
                        )
                        .animate(delay: 200.ms)
                        .fadeIn()
                        .slideX(begin: 0.05, end: 0),
                    const SizedBox(height: 12),
                  ],

                  // Fitbit
                  _DeviceCard(
                    icon: '📊',
                    title: 'Fitbit',
                    subtitle: 'Heart rate, sleep, stress score, skin temp',
                    isConnected: controller.fitbitConnected.value,
                    isConfigured: controller.fitbitIsConfigured,
                    onConnect: controller.connectFitbit,
                    onDisconnect: controller.disconnectFitbit,
                  ).animate(delay: 260.ms).fadeIn().slideX(begin: 0.05, end: 0),

                  const SizedBox(height: 12),

                  // Oura Ring
                  _DeviceCard(
                    icon: '💍',
                    title: 'Oura Ring',
                    subtitle: 'Readiness, HRV, sleep score, SpO₂, body temp',
                    isConnected: controller.ouraConnected.value,
                    isConfigured: controller.ouraIsConfigured,
                    onConnect: controller.connectOura,
                    onDisconnect: controller.disconnectOura,
                  ).animate(delay: 320.ms).fadeIn().slideX(begin: 0.05, end: 0),

                  const SizedBox(height: 32),

                  // View signals button
                  if (controller.anyDeviceConnected) ...[
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.teal,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.sensors_rounded),
                        label: const Text('View My Signals'),
                        onPressed: () => Get.toNamed(AppRoutes.signals),
                      ),
                    ).animate(delay: 400.ms).fadeIn(),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.muted,
                          side: const BorderSide(color: AppTheme.divider),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.settings_rounded, size: 18),
                        label: const Text('Manage Devices'),
                        onPressed: () => Get.toNamed(AppRoutes.wearablesManage),
                      ),
                    ).animate(delay: 450.ms).fadeIn(),
                  ],
                ],
              );
            }),

            const SizedBox(height: 16),

            // Sync status
            Obx(
              () => controller.syncStatus.value.isNotEmpty
                  ? Center(
                      child: Text(
                        controller.syncStatus.value,
                        style: AppTheme.bodySmall.copyWith(
                          color: AppTheme.muted,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),

            const SizedBox(height: 40),

            _PrivacyNote().animate(delay: 500.ms).fadeIn(),
          ],
        ),
      ),
    );
  }
}

// ─── Risk Score Banner ────────────────────────────────────────────────────

class _RiskScoreBanner extends StatelessWidget {
  final WearablesController controller;
  const _RiskScoreBanner({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final score = controller.currentRiskScore.value;
      if (score == 0.0) return const SizedBox.shrink();

      final color = score >= 6.0
          ? AppTheme.crisis
          : score >= 3.5
          ? AppTheme.warning
          : AppTheme.teal;

      final label = score >= 6.0
          ? 'Elevated Risk'
          : score >= 3.5
          ? 'Moderate Risk'
          : 'All Clear';

      return Container(
        margin: const EdgeInsets.only(top: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(Icons.monitor_heart_outlined, color: color, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTheme.headlineMedium.copyWith(color: color),
                  ),
                  Text(
                    'Pre-relapse risk: ${score.toStringAsFixed(1)}/10',
                    style: AppTheme.bodySmall,
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () => Get.toNamed(AppRoutes.signals),
              child: Text(
                'Details',
                style: AppTheme.bodySmall.copyWith(color: color),
              ),
            ),
          ],
        ),
      );
    });
  }
}

// ─── Device Card ──────────────────────────────────────────────────────────

class _DeviceCard extends StatelessWidget {
  final String icon;
  final String title;
  final String subtitle;
  final bool isConnected;
  final bool isConfigured;
  final VoidCallback onConnect;
  final VoidCallback? onDisconnect;

  const _DeviceCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isConnected,
    required this.isConfigured,
    required this.onConnect,
    this.onDisconnect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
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
          Text(icon, style: const TextStyle(fontSize: 32)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: AppTheme.bodySmall.copyWith(color: AppTheme.mutedDark),
                ),
                if (!isConfigured)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Not configured — add API keys to build',
                      style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.warning,
                        fontSize: 11,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isConnected)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.teal.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.teal.withOpacity(0.3)),
                  ),
                  child: Text(
                    'Connected',
                    style: AppTheme.bodySmall.copyWith(
                      color: AppTheme.teal,
                      fontSize: 11,
                    ),
                  ),
                ),
                if (onDisconnect != null)
                  IconButton(
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: AppTheme.mutedDark,
                    ),
                    onPressed: onDisconnect,
                    tooltip: 'Disconnect',
                  ),
              ],
            )
          else
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: isConfigured
                    ? AppTheme.teal
                    : AppTheme.surface,
                foregroundColor: isConfigured ? Colors.white : AppTheme.muted,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
              onPressed: isConfigured ? onConnect : null,
              child: const Text('Connect', style: TextStyle(fontSize: 13)),
            ),
        ],
      ),
    );
  }
}

// ─── Privacy Note ─────────────────────────────────────────────────────────

class _PrivacyNote extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.lock_outline_rounded,
                color: AppTheme.muted,
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                'Privacy',
                style: AppTheme.bodySmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppTheme.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Only anomalous signal events (deviations from your personal baseline) are stored — never raw biometric streams, GPS, or journal content.',
            style: AppTheme.bodySmall.copyWith(
              color: AppTheme.mutedDark,
              height: 1.5,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
