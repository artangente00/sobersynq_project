import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import 'package:sober_synq/core/models/wearable_models.dart';
import 'package:sober_synq/core/theme/app_theme.dart';
import '../controllers/wearables_controller.dart';

class DeviceManagementScreen extends StatelessWidget {
  const DeviceManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.isRegistered<WearablesController>()
        ? Get.find<WearablesController>()
        : Get.put(WearablesController());

    return Scaffold(
      backgroundColor: AppTheme.midnight,
      appBar: AppBar(
        backgroundColor: AppTheme.midnight,
        title: const Text('Manage Devices', style: AppTheme.headlineMedium),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppTheme.divider),
        ),
        actions: [
          Obx(() => IconButton(
                icon: Icon(
                  Icons.sync_rounded,
                  color: controller.isSyncing.value
                      ? AppTheme.muted
                      : AppTheme.teal,
                ),
                onPressed:
                    controller.isSyncing.value ? null : controller.sync,
                tooltip: 'Sync now',
              )),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Connected Devices ───
            const Text('Connected', style: AppTheme.headlineMedium)
                .animate(delay: 50.ms)
                .fadeIn(),
            const SizedBox(height: 12),
            Obx(() {
              final tiles =
                  _buildConnectedTiles(context, controller);
              if (tiles.isEmpty) {
                return _NoDevicesPlaceholder()
                    .animate(delay: 100.ms)
                    .fadeIn();
              }
              return Column(children: tiles);
            }),

            const SizedBox(height: 28),

            // ─── Available Devices ───
            const Text('Add a device', style: AppTheme.headlineMedium)
                .animate(delay: 150.ms)
                .fadeIn(),
            const SizedBox(height: 4),
            Text(
              'Connect additional wearables to enrich your signal data.',
              style: AppTheme.bodySmall.copyWith(color: AppTheme.muted),
            ).animate(delay: 200.ms).fadeIn(),
            const SizedBox(height: 12),
            Obx(() {
              final tiles =
                  _buildAvailableTiles(context, controller);
              if (tiles.isEmpty) {
                return _AllDevicesConnectedNote()
                    .animate(delay: 250.ms)
                    .fadeIn();
              }
              return Column(children: tiles);
            }),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildConnectedTiles(
      BuildContext context, WearablesController c) {
    final tiles = <Widget>[];
    var delay = 100;

    if (c.healthKitConnected.value &&
        defaultTargetPlatform == TargetPlatform.iOS) {
      tiles.add(
        Obx(() => _ConnectedDeviceTile(
              device: WearableDevice.appleWatch,
              lastSync: c.healthKitLastSync.value,
              canDisconnect: false,
              onDisconnect: () {},
              onReplace: () =>
                  _showAppleWatchReplaceNote(context),
            ))
            .animate(delay: Duration(milliseconds: delay))
            .fadeIn()
            .slideX(begin: 0.05, end: 0),
      );
      delay += 60;
    }
    if (c.fitbitConnected.value) {
      tiles.add(
        Obx(() => _ConnectedDeviceTile(
              device: WearableDevice.fitbit,
              lastSync: c.fitbitLastSync.value,
              canDisconnect: true,
              onDisconnect: () =>
                  _showDisconnectSheet(context, c, WearableDevice.fitbit),
              onReplace: () =>
                  _showReplaceSheet(context, c, WearableDevice.fitbit),
            ))
            .animate(delay: Duration(milliseconds: delay))
            .fadeIn()
            .slideX(begin: 0.05, end: 0),
      );
      delay += 60;
    }
    if (c.ouraConnected.value) {
      tiles.add(
        Obx(() => _ConnectedDeviceTile(
              device: WearableDevice.ouraRing,
              lastSync: c.ouraLastSync.value,
              canDisconnect: true,
              onDisconnect: () =>
                  _showDisconnectSheet(context, c, WearableDevice.ouraRing),
              onReplace: () =>
                  _showReplaceSheet(context, c, WearableDevice.ouraRing),
            ))
            .animate(delay: Duration(milliseconds: delay))
            .fadeIn()
            .slideX(begin: 0.05, end: 0),
      );
    }
    return tiles;
  }

  List<Widget> _buildAvailableTiles(
      BuildContext context, WearablesController c) {
    final tiles = <Widget>[];
    var delay = 250;

    if (!c.healthKitConnected.value &&
        defaultTargetPlatform == TargetPlatform.iOS) {
      tiles.add(
        _AvailableDeviceTile(
          device: WearableDevice.appleWatch,
          onAdd: c.connectHealthKit,
          isConfigured: true,
        )
            .animate(delay: Duration(milliseconds: delay))
            .fadeIn()
            .slideX(begin: 0.05, end: 0),
      );
      delay += 60;
    }
    if (!c.fitbitConnected.value) {
      tiles.add(
        _AvailableDeviceTile(
          device: WearableDevice.fitbit,
          onAdd: c.connectFitbit,
          isConfigured: c.fitbitIsConfigured,
        )
            .animate(delay: Duration(milliseconds: delay))
            .fadeIn()
            .slideX(begin: 0.05, end: 0),
      );
      delay += 60;
    }
    if (!c.ouraConnected.value) {
      tiles.add(
        _AvailableDeviceTile(
          device: WearableDevice.ouraRing,
          onAdd: c.connectOura,
          isConfigured: c.ouraIsConfigured,
        )
            .animate(delay: Duration(milliseconds: delay))
            .fadeIn()
            .slideX(begin: 0.05, end: 0),
      );
    }
    return tiles;
  }
}

// ─── Bottom sheets ────────────────────────────────────────────────────────────

void _showDisconnectSheet(
    BuildContext context, WearablesController c, WearableDevice device) {
  final name = _deviceName(device);
  final icon = _deviceIcon(device);

  showModalBottomSheet(
    context: context,
    backgroundColor: AppTheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    isScrollControlled: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(
          24, 20, 24, MediaQuery.of(ctx).viewInsets.bottom + 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Text(icon, style: const TextStyle(fontSize: 36)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Disconnect $name',
                        style: AppTheme.headlineLarge),
                    const SizedBox(height: 4),
                    Text('Are you sure?',
                        style: AppTheme.bodySmall
                            .copyWith(color: AppTheme.muted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.crisis.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.crisis.withOpacity(0.25)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.warning_amber_rounded,
                    color: AppTheme.warning, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Disconnecting will pause signal tracking for $name. '
                    'Your pre-relapse detection accuracy may decrease.',
                    style: AppTheme.bodySmall.copyWith(height: 1.6),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.divider),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded,
                    color: AppTheme.teal, size: 20),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Your 14-day baseline will be preserved for 30 days. '
                    'Reconnecting within that window will resume where you left off.',
                    style: AppTheme.bodySmall,
                  ),
                ),
              ],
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
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Keep Connected'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.crisis,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    if (device == WearableDevice.fitbit) {
                      c.disconnectFitbit();
                    } else if (device == WearableDevice.ouraRing) {
                      c.disconnectOura();
                    }
                  },
                  child: const Text('Disconnect'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

void _showReplaceSheet(
    BuildContext context, WearablesController c, WearableDevice oldDevice) {
  final candidates = <WearableDevice>[];
  if (!c.healthKitConnected.value &&
      defaultTargetPlatform == TargetPlatform.iOS) {
    candidates.add(WearableDevice.appleWatch);
  }
  if (!c.fitbitConnected.value) candidates.add(WearableDevice.fitbit);
  if (!c.ouraConnected.value) candidates.add(WearableDevice.ouraRing);

  showModalBottomSheet(
    context: context,
    backgroundColor: AppTheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    isScrollControlled: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(
          24, 20, 24, MediaQuery.of(ctx).viewInsets.bottom + 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text('Replace ${_deviceName(oldDevice)}',
              style: AppTheme.headlineLarge),
          const SizedBox(height: 8),
          Text(
            'This will disconnect ${_deviceName(oldDevice)} and connect the new device. Your baseline data is preserved.',
            style: AppTheme.bodySmall
                .copyWith(color: AppTheme.muted, height: 1.6),
          ),
          const SizedBox(height: 20),
          if (candidates.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.midnight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.divider),
              ),
              child: Text(
                'All other devices are already connected.',
                style: AppTheme.bodySmall.copyWith(color: AppTheme.muted),
              ),
            )
          else
            ...candidates.map((device) => _ReplaceOptionRow(
                  device: device,
                  isConfigured: device == WearableDevice.fitbit
                      ? c.fitbitIsConfigured
                      : device == WearableDevice.ouraRing
                          ? c.ouraIsConfigured
                          : true,
                  onTap: () {
                    Navigator.of(ctx).pop();
                    c.replaceDevice(oldDevice, device);
                  },
                )),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(
                'Cancel',
                style: AppTheme.bodySmall.copyWith(color: AppTheme.muted),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

void _showAppleWatchReplaceNote(BuildContext context) {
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
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Row(
            children: [
              Text('⌚', style: TextStyle(fontSize: 36)),
              SizedBox(width: 14),
              Text('Apple Watch / HealthKit', style: AppTheme.headlineLarge),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.midnight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.divider),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded,
                    color: AppTheme.teal, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Apple Watch / HealthKit cannot be disconnected from within the app. '
                    'To stop sharing data, go to iPhone Settings → Health → Data Access & Devices.',
                    style: AppTheme.bodySmall.copyWith(height: 1.6),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.teal,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('OK'),
            ),
          ),
        ],
      ),
    ),
  );
}

// ─── Helper functions ─────────────────────────────────────────────────────────

String _deviceName(WearableDevice d) {
  switch (d) {
    case WearableDevice.appleWatch:
      return 'Apple Watch';
    case WearableDevice.fitbit:
      return 'Fitbit';
    case WearableDevice.ouraRing:
      return 'Oura Ring';
    default:
      return 'Device';
  }
}

String _deviceIcon(WearableDevice d) {
  switch (d) {
    case WearableDevice.appleWatch:
      return '⌚';
    case WearableDevice.fitbit:
      return '📊';
    case WearableDevice.ouraRing:
      return '💍';
    default:
      return '📡';
  }
}

List<String> _signalsForDevice(WearableDevice d) {
  switch (d) {
    case WearableDevice.appleWatch:
      return ['HRV', 'Heart Rate', 'Sleep', 'Steps', 'SpO₂'];
    case WearableDevice.fitbit:
      return ['Heart Rate', 'Sleep', 'Stress', 'Skin Temp'];
    case WearableDevice.ouraRing:
      return ['Readiness', 'HRV', 'Sleep', 'SpO₂', 'Body Temp'];
    default:
      return [];
  }
}

String _formatLastSync(DateTime dt) {
  final diff = DateTime.now().difference(dt);
  if (diff.inMinutes < 2) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  return '${diff.inDays}d ago';
}

// ─── _ConnectedDeviceTile ─────────────────────────────────────────────────────

class _ConnectedDeviceTile extends StatelessWidget {
  final WearableDevice device;
  final DateTime? lastSync;
  final bool canDisconnect;
  final VoidCallback onDisconnect;
  final VoidCallback onReplace;

  const _ConnectedDeviceTile({
    required this.device,
    required this.lastSync,
    required this.canDisconnect,
    required this.onDisconnect,
    required this.onReplace,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.teal.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(_deviceIcon(device),
                  style: const TextStyle(fontSize: 32)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          _deviceName(device),
                          style: AppTheme.bodyMedium.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.teal.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                                color: AppTheme.teal.withOpacity(0.3)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppTheme.teal,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Active',
                                style: AppTheme.bodySmall.copyWith(
                                    color: AppTheme.teal,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      lastSync != null
                          ? 'Last synced ${_formatLastSync(lastSync!)}'
                          : 'Never synced',
                      style: AppTheme.bodySmall
                          .copyWith(color: AppTheme.mutedDark),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _signalsForDevice(device)
                .map((signal) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.midnight,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppTheme.divider),
                      ),
                      child: Text(
                        signal,
                        style: AppTheme.bodySmall.copyWith(
                            fontSize: 10, color: AppTheme.muted),
                      ),
                    ))
                .toList(),
          ),
          Divider(
              color: AppTheme.divider, height: 24, thickness: 1),
          Row(
            children: [
              if (canDisconnect) ...[
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.crisis,
                      side: BorderSide(
                          color: AppTheme.crisis.withOpacity(0.4)),
                      padding:
                          const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.link_off_rounded, size: 16),
                    label: const Text('Disconnect',
                        style: TextStyle(fontSize: 13)),
                    onPressed: onDisconnect,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.muted,
                    side: const BorderSide(color: AppTheme.divider),
                    padding:
                        const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                  label: const Text('Replace',
                      style: TextStyle(fontSize: 13)),
                  onPressed: onReplace,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── _AvailableDeviceTile ─────────────────────────────────────────────────────

class _AvailableDeviceTile extends StatelessWidget {
  final WearableDevice device;
  final VoidCallback onAdd;
  final bool isConfigured;

  const _AvailableDeviceTile({
    required this.device,
    required this.onAdd,
    required this.isConfigured,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Row(
        children: [
          Text(_deviceIcon(device),
              style: const TextStyle(fontSize: 32)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _deviceName(device),
                  style: AppTheme.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary),
                ),
                const SizedBox(height: 4),
                if (!isConfigured)
                  Text(
                    'Needs API keys to activate',
                    style: AppTheme.bodySmall
                        .copyWith(color: AppTheme.warning, fontSize: 11),
                  )
                else
                  Text(
                    'Not connected',
                    style: AppTheme.bodySmall
                        .copyWith(color: AppTheme.mutedDark),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  isConfigured ? AppTheme.teal : AppTheme.surface,
              foregroundColor:
                  isConfigured ? Colors.white : AppTheme.muted,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            ),
            onPressed: isConfigured ? onAdd : null,
            child: const Text('Add', style: TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
  }
}

// ─── _ReplaceOptionRow ────────────────────────────────────────────────────────

class _ReplaceOptionRow extends StatelessWidget {
  final WearableDevice device;
  final bool isConfigured;
  final VoidCallback onTap;

  const _ReplaceOptionRow({
    required this.device,
    required this.isConfigured,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isConfigured ? onTap : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.midnight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.divider),
        ),
        child: Row(
          children: [
            Text(_deviceIcon(device),
                style: const TextStyle(fontSize: 28)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _deviceName(device),
                    style: AppTheme.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isConfigured
                            ? AppTheme.textPrimary
                            : AppTheme.muted),
                  ),
                  if (!isConfigured)
                    Text(
                      'Needs API keys',
                      style: AppTheme.bodySmall
                          .copyWith(color: AppTheme.warning, fontSize: 11),
                    ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: isConfigured ? AppTheme.teal : AppTheme.mutedDark,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── _NoDevicesPlaceholder ────────────────────────────────────────────────────

class _NoDevicesPlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: Column(
          children: [
            const Icon(Icons.watch_off_outlined,
                color: AppTheme.mutedDark, size: 40),
            const SizedBox(height: 12),
            Text(
              'No devices connected yet',
              style: AppTheme.bodyMedium.copyWith(color: AppTheme.muted),
            ),
            const SizedBox(height: 8),
            Text(
              'Add a wearable below to start tracking.',
              style: AppTheme.bodySmall.copyWith(color: AppTheme.mutedDark),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── _AllDevicesConnectedNote ─────────────────────────────────────────────────

class _AllDevicesConnectedNote extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline_rounded,
              color: AppTheme.teal, size: 20),
          const SizedBox(width: 10),
          Text(
            'All supported devices are connected.',
            style: AppTheme.bodySmall.copyWith(color: AppTheme.muted),
          ),
        ],
      ),
    );
  }
}
