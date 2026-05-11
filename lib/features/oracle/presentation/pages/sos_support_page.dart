import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart';
import '../../../emergency/presentation/controllers/emergency_controller.dart';

class SosSupportPage extends StatelessWidget {
  const SosSupportPage({super.key});

  EmergencyController _ensureController() {
    if (Get.isRegistered<EmergencyController>()) {
      return Get.find<EmergencyController>();
    }
    return Get.put(EmergencyController());
  }

  Future<void> _handleBack(BuildContext context) async {
    // Same pattern as your VoiceSessionPage
    Get.closeAllSnackbars();

    // If an overlay is open (dialog/bottomsheet), close it first
    if (Get.isDialogOpen == true || Get.isBottomSheetOpen == true) {
      Get.back(closeOverlays: true);
      return;
    }

    // Prefer Flutter navigator pop
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
      return;
    }

    // Fallback: GetX back (will close overlays if any)
    try {
      Get.back(closeOverlays: true);
    } catch (_) {
      // last resort: do nothing (avoid crashing)
    }
  }

  @override
  Widget build(BuildContext context) {
    final emergencyController = _ensureController();

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;
        await _handleBack(context);
      },
      child: Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => _handleBack(context),
          ),
          centerTitle: true,
          title: const Text('Immediate Support'),
        ),
        body: Container(
          width: double.infinity,
          padding: EdgeInsets.all(UiScale.s(16)),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF0E1231), Color(0xFF0A0C1F)],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _supportCard(
                svgAsset: 'assets/icons/phone-icon 1.svg',
                label: 'Crisis Hotline: 911',
                onTap: emergencyController.callCrisisHotline,
              ),
              SizedBox(height: UiScale.s(12)),
              _supportCard(
                svgAsset: 'assets/icons/friends-icon 1.svg',
                label: 'Call My Sponsor',
                onTap: emergencyController.callSponsor,
              ),
              SizedBox(height: UiScale.s(12)),
              _supportCard(
                svgAsset: 'assets/icons/regular-crystal-ball 1.svg',
                label: 'Chat Celion',
                onTap: () => _handleBack(context),
              ),
              const Spacer(),
              Column(
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    color: Colors.white70,
                    size: UiScale.s(40),
                  ),
                  SizedBox(height: UiScale.s(8)),
                  Text(
                    'You Are Protected',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: UiScale.s(20),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: UiScale.s(4)),
                  const Text(
                    'Help is on the way. This feeling will pass.',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _supportCard({
    required String svgAsset,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.04),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.deepPurpleAccent, width: 1),
        ),
        child: Row(
          children: [
            SvgPicture.asset(
              svgAsset,
              width: 24,
              height: 24,
              color: const Color(0xFFFF0004),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white70),
          ],
        ),
      ),
    );
  }
}
