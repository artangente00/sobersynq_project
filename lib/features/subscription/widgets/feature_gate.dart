// =============================================================================
// FILE: lib/features/subscription/widgets/feature_gate.dart
// =============================================================================

import 'package:flutter/material.dart';
import '../services/subscription_manager.dart';

class FeatureGate extends StatelessWidget {
  final String feature;
  final SubscriptionManager subscriptionManager;
  final Widget child;
  final Widget? lockedWidget;

  const FeatureGate({
    Key? key,
    required this.feature,
    required this.subscriptionManager,
    required this.child,
    this.lockedWidget,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (subscriptionManager.hasFeature(feature)) {
      return child;
    }

    return lockedWidget ?? _buildLockedUI(context);
  }

  Widget _buildLockedUI(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.lock, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          const Text('This feature requires a subscription'),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              // Navigate to paywall
            },
            child: const Text('Upgrade Now'),
          ),
        ],
      ),
    );
  }
}
