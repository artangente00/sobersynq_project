import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sober_synq/core/widgets/custom_background.dart';
import 'package:sober_synq/core/widgets/custom_card.dart';
import 'package:sober_synq/core/widgets/glass_ring.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart'; // ✅ UiScale import
import '../controllers/profile_controller.dart';

class PrivacySettingsPage extends StatelessWidget {
  const PrivacySettingsPage({super.key});

  ProfileController _findController() {
    try {
      return Get.find<ProfileController>();
    } catch (_) {
      return Get.put(ProfileController());
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _findController();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(horizontal: UiScale.s(20)),
                      child: Column(
                        children: [
                          SizedBox(height: UiScale.s(20)),
                          _buildEmailCard(controller),
                          SizedBox(height: UiScale.s(14)),
                          _buildPasswordCard(controller),
                          SizedBox(height: UiScale.s(24)),
                        ],
                      ),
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

  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: UiScale.s(20),
        vertical: UiScale.s(16),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: Get.back,
            child: GlassRing(
              stroke: 0.8,
              size: UiScale.s(40),
              child: Icon(
                Icons.arrow_back_ios_new,
                size: UiScale.s(16),
                color: Colors.white,
              ),
            ),
          ),
          SizedBox(width: UiScale.s(12)),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Privacy Settings',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: UiScale.s(18),
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: UiScale.s(4)),
              Text(
                'Manage your email and password',
                style: AppTheme.caption.copyWith(
                  color: AppTheme.textSecondary,
                  fontSize: UiScale.s(12),
                ),
              ),
            ],
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildEmailCard(ProfileController controller) {
    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GlassRing(
                stroke: 0.8,
                size: UiScale.s(40),
                child: Icon(
                  Icons.email_outlined,
                  color: Colors.white,
                  size: UiScale.s(20),
                ),
              ),
              SizedBox(width: UiScale.s(12)),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Email',
                    style: AppTheme.bodyMedium.copyWith(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: UiScale.s(16),
                    ),
                  ),
                  SizedBox(height: UiScale.s(2)),
                  Text(
                    'Used for login and notifications',
                    style: AppTheme.caption.copyWith(
                      color: AppTheme.textSecondary,
                      fontSize: UiScale.s(13),
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: UiScale.s(12)),
          Obx(
            () => Text(
              controller.userEmail.value.isNotEmpty
                  ? controller.userEmail.value
                  : 'Not set',
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: UiScale.s(14),
              ),
            ),
          ),
          SizedBox(height: UiScale.s(14)),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: controller.showChangeEmailDialog,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                foregroundColor: AppTheme.textPrimary,
                elevation: 0,
                side: BorderSide(
                  color: AppTheme.textSecondary.withOpacity(0.3),
                  width: UiScale.s(1.2),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(UiScale.s(14)),
                ),
                padding: EdgeInsets.symmetric(vertical: UiScale.s(12)),
              ),
              child: Text(
                'Change Email',
                style: TextStyle(fontSize: UiScale.s(14)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordCard(ProfileController controller) {
    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GlassRing(
                stroke: 0.8,
                size: UiScale.s(40),
                child: Icon(
                  Icons.lock_outline,
                  color: Colors.white,
                  size: UiScale.s(20),
                ),
              ),
              SizedBox(width: UiScale.s(12)),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Password',
                    style: AppTheme.bodyMedium.copyWith(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: UiScale.s(16),
                    ),
                  ),
                  SizedBox(height: UiScale.s(2)),
                  Text(
                    'Secure your account',
                    style: AppTheme.caption.copyWith(
                      color: AppTheme.textSecondary,
                      fontSize: UiScale.s(13),
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: UiScale.s(12)),
          Text(
            '••••••••',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: UiScale.s(14),
            ),
          ),
          SizedBox(height: UiScale.s(14)),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: controller.showChangePasswordDialog,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.buttonColor.withOpacity(0.14),
                foregroundColor: AppTheme.buttonColor,
                elevation: 0,
                side: BorderSide(
                  color: AppTheme.buttonColor,
                  width: UiScale.s(1.2),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(UiScale.s(14)),
                ),
                padding: EdgeInsets.symmetric(vertical: UiScale.s(12)),
              ),
              child: Text(
                'Change Password',
                style: TextStyle(fontSize: UiScale.s(14)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
