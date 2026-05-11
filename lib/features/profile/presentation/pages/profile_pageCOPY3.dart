import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';

import 'package:sober_synq/routes/app_routes.dart';
import 'package:sober_synq/core/theme/app_theme.dart';
import 'package:sober_synq/core/widgets/custom_background.dart';
import 'package:sober_synq/core/utils/ui_scale.dart';
import '../controllers/profile_controller.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  /// ✅ Back should ALWAYS go to PublicProfilePage (AppRoutes.userProfile)
  /// Uses ScaffoldMessenger (not Get.closeAllSnackbars) to avoid the GetX snackbar crash.
  Future<void> _handleBack(BuildContext context) async {
    // Clear any Material snackbars safely
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    // Close overlays if open (dialogs/bottom sheets)
    if (Get.isDialogOpen == true || Get.isBottomSheetOpen == true) {
      try {
        Navigator.of(context, rootNavigator: true).pop();
      } catch (_) {
        // ignore
      }
    }

    // ✅ Always route to Public Profile
    // offNamed removes this page from stack (so you won't come back here on another back press)
    Get.offNamed(AppRoutes.userProfile);
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ProfileController());

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;
        await _handleBack(context);
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0A1628),
        body: CustomBackground(
          child: SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: UiScale.s(20),
                vertical: UiScale.s(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(context, controller),
                  SizedBox(height: UiScale.s(24)),

                  _buildProfileCard(controller),
                  SizedBox(height: UiScale.s(24)),

                  _buildPremiumSection(controller),
                  SizedBox(height: UiScale.s(24)),

                  _buildFeatureGrid(controller),
                  SizedBox(height: UiScale.s(24)),

                  _buildSupportSection(controller),
                  SizedBox(height: UiScale.s(20)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ProfileController controller) {
    return Row(
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _handleBack(context),
          child: Container(
            padding: EdgeInsets.all(UiScale.s(8)),
            child: Icon(
              Icons.arrow_back_ios_new,
              color: Colors.white,
              size: UiScale.s(20),
            ),
          ),
        ),
        SizedBox(width: UiScale.s(12)),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Settings',
              style: TextStyle(
                color: Colors.white,
                fontSize: UiScale.s(20),
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: UiScale.s(2)),
            Text(
              'Customize your app experience',
              style: TextStyle(
                color: Colors.white.withOpacity(0.6),
                fontSize: UiScale.s(12),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ✅ Use Stack so the edit button doesn't squeeze the Row and cause overflow
  Widget _buildProfileCard(ProfileController controller) {
    return Container(
      padding: EdgeInsets.all(UiScale.s(20)),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2942),
        borderRadius: BorderRadius.circular(UiScale.s(24)),
        border: Border.all(
          color: const Color(0xFF2D4A7C),
          width: UiScale.s(1.5),
        ),
      ),
      child: Stack(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Profile Avatar
              Obx(() {
                final photoUrl = controller.profilePhotoUrl.value;
                final hasPhoto = photoUrl != null && photoUrl.isNotEmpty;

                return Container(
                  width: UiScale.s(70),
                  height: UiScale.s(70),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF4A9EFF),
                      width: UiScale.s(2.5),
                    ),
                  ),
                  child: ClipOval(
                    child: hasPhoto
                        ? Image.network(
                            photoUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                _profileAvatarPlaceholder(),
                          )
                        : _profileAvatarPlaceholder(),
                  ),
                );
              }),
              SizedBox(width: UiScale.s(16)),

              // User Info (give it space on the right so text never collides with the edit icon)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: UiScale.s(44)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Obx(
                        () => Text(
                          controller.userName.value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: UiScale.s(22),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      SizedBox(height: UiScale.s(4)),
                      Obx(
                        () => Text(
                          controller.userBio.value.isNotEmpty
                              ? controller.userBio.value
                              : 'Spiritual Growth Journey',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.7),
                            fontSize: UiScale.s(13),
                          ),
                        ),
                      ),
                      SizedBox(height: UiScale.s(8)),
                      Row(
                        children: [
                          Container(
                            width: UiScale.s(8),
                            height: UiScale.s(8),
                            decoration: const BoxDecoration(
                              color: Color(0xFF4ADE80),
                              shape: BoxShape.circle,
                            ),
                          ),
                          SizedBox(width: UiScale.s(6)),
                          Expanded(
                            child: Obx(
                              () => Text(
                                controller.getFormattedJoinDate(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.6),
                                  fontSize: UiScale.s(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Edit Button (positioned top-right, no longer affects Row width)
          Positioned(
            top: 0,
            right: 0,
            child: GestureDetector(
              onTap: controller.navigateToEditProfile,
              child: Container(
                width: UiScale.s(40),
                height: UiScale.s(40),
                alignment: Alignment.center,
                child: Icon(
                  Icons.edit_outlined,
                  color: Colors.white,
                  size: UiScale.s(20),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileAvatarPlaceholder() {
    return Container(
      color: const Color(0xFF2D4A7C),
      alignment: Alignment.center,
      child: Icon(Icons.person, size: UiScale.s(35), color: Colors.white70),
    );
  }

  Widget _buildPremiumSection(ProfileController controller) {
    return Container(
      padding: EdgeInsets.all(UiScale.s(24)),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2942),
        borderRadius: BorderRadius.circular(UiScale.s(24)),
        border: Border.all(
          color: const Color(0xFF2D4A7C),
          width: UiScale.s(1.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(UiScale.s(8)),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(UiScale.s(8)),
                ),
                child: Icon(
                  Icons.workspace_premium_outlined,
                  color: Colors.white,
                  size: UiScale.s(20),
                ),
              ),
              SizedBox(width: UiScale.s(12)),
              Text(
                'Unlock Premium Features',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: UiScale.s(16),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(height: UiScale.s(20)),
          _buildPremiumFeature('Unlimited Oracle Chat'),
          SizedBox(height: UiScale.s(12)),
          _buildPremiumFeature('Advanced AI Responses'),
          SizedBox(height: UiScale.s(12)),
          _buildPremiumFeature('Premium Spiritual Guidance'),
          SizedBox(height: UiScale.s(24)),
          Obx(
            () => GestureDetector(
              onTap: controller.isSubscriptionLoading
                  ? null
                  : () {
                      if (controller.isPremium) {
                        Get.snackbar(
                          'Premium Active',
                          'Your subscription is active until ${controller.subscriptionExpiry}',
                          snackPosition: SnackPosition.BOTTOM,
                          backgroundColor: const Color(0xFF4CAF50),
                          colorText: Colors.white,
                        );
                      } else {
                        controller.subscribeMonthly();
                      }
                    },
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(vertical: UiScale.s(14)),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(UiScale.s(16)),
                  border: Border.all(
                    color: controller.isPremium
                        ? const Color(0xFF4CAF50)
                        : Colors.white.withOpacity(0.3),
                    width: UiScale.s(1.5),
                  ),
                ),
                child: controller.isSubscriptionLoading
                    ? Center(
                        child: SizedBox(
                          height: UiScale.s(20),
                          width: UiScale.s(20),
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        ),
                      )
                    : Text(
                        controller.isPremium
                            ? 'Premium Active - ${controller.subscriptionExpiry}'
                            : 'Monthly - \$20/month',
                        style: TextStyle(
                          color: controller.isPremium
                              ? const Color(0xFF4CAF50)
                              : Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: UiScale.s(15),
                        ),
                        textAlign: TextAlign.center,
                      ),
              ),
            ),
          ),
          SizedBox(height: UiScale.s(12)),
          Obx(
            () => GestureDetector(
              onTap: controller.isSubscriptionLoading
                  ? null
                  : controller.restorePurchases,
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(vertical: UiScale.s(14)),
                child: Text(
                  'Restore Purchases',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.5),
                    fontWeight: FontWeight.w500,
                    fontSize: UiScale.s(14),
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPremiumFeature(String text) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(UiScale.s(4)),
          decoration: BoxDecoration(
            color: const Color(0xFF4A9EFF).withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.check,
            color: const Color(0xFF4A9EFF),
            size: UiScale.s(16),
          ),
        ),
        SizedBox(width: UiScale.s(12)),
        Text(
          text,
          style: TextStyle(
            color: Colors.white,
            fontSize: UiScale.s(14),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureGrid(ProfileController controller) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildFeatureCard(
                icon: "assets/icons/lock.svg",
                title: 'Milestone Vault',
                subtitle: 'Past posts & insights',
                onTap: () => controller.onQuickAccessTap('milestone_vault'),
              ),
            ),
            SizedBox(width: UiScale.s(16)),
            Expanded(
              child: _buildFeatureCard(
                icon: "assets/icons/peopleGroupIcon.svg",
                title: 'Recovery Lineage',
                subtitle: 'Map sponsor family',
                onTap: () => controller.onQuickAccessTap('recovery_lineage'),
              ),
            ),
          ],
        ),
        SizedBox(height: UiScale.s(16)),
        GestureDetector(
          onTap: () => controller.onQuickAccessTap('all_features'),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(UiScale.s(20)),
            decoration: BoxDecoration(
              color: const Color(0xFF1A2942),
              borderRadius: BorderRadius.circular(UiScale.s(20)),
              border: Border.all(
                color: const Color(0xFF2D4A7C),
                width: UiScale.s(1.5),
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: EdgeInsets.all(UiScale.s(12)),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(UiScale.s(12)),
                  ),
                  child: ColorFiltered(
                    colorFilter: const ColorFilter.mode(
                      Color(0xFF00E5FF),
                      BlendMode.srcIn,
                    ),
                    child: Image.asset(
                      "assets/images/briefcase_icon_1.png",
                      height: UiScale.s(28),
                      width: UiScale.s(28),
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(
                          Icons.work_outline,
                          color: const Color(0xFF00E5FF),
                          size: UiScale.s(28),
                        );
                      },
                    ),
                  ),
                ),
                SizedBox(height: UiScale.s(12)),
                Text(
                  'All Features',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: UiScale.s(14),
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: UiScale.s(4)),
                Text(
                  'Explore all the tools',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                    fontSize: UiScale.s(11),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureCard({
    required String icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final isSvg = icon.toLowerCase().endsWith('.svg');

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(UiScale.s(20)),
        decoration: BoxDecoration(
          color: const Color(0xFF1A2942),
          borderRadius: BorderRadius.circular(UiScale.s(20)),
          border: Border.all(
            color: const Color(0xFF2D4A7C),
            width: UiScale.s(1.5),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(UiScale.s(12)),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(UiScale.s(12)),
              ),
              child: isSvg
                  ? SvgPicture.asset(
                      icon,
                      color: Colors.white,
                      height: UiScale.s(28),
                      width: UiScale.s(28),
                    )
                  : Image.asset(
                      icon,
                      height: UiScale.s(28),
                      width: UiScale.s(28),
                      fit: BoxFit.contain,
                      color: Colors.white,
                    ),
            ),
            SizedBox(height: UiScale.s(12)),
            Text(
              title,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: UiScale.s(14),
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: UiScale.s(4)),
            Text(
              subtitle,
              style: TextStyle(
                color: Colors.white.withOpacity(0.6),
                fontSize: UiScale.s(11),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSupportSection(ProfileController controller) {
    return Column(
      children: [
        _buildSupportOption(
          icon: Icons.shield_outlined,
          title: 'Privacy Policy',
          subtitle: 'How We Protect Your Data',
          onTap: controller.navigateToPrivacyPolicy,
        ),
        SizedBox(height: UiScale.s(16)),
        _buildSupportOption(
          icon: Icons.person_remove_outlined,
          title: 'Remove Account',
          subtitle: 'Permanently Deletes Your Account',
          onTap: controller.removeAccount,
        ),
        SizedBox(height: UiScale.s(16)),
        _buildSupportOption(
          icon: Icons.logout_outlined,
          title: 'Sign Out',
          subtitle: 'You can sign back in anytime',
          onTap: controller.signOut,
        ),
      ],
    );
  }

  Widget _buildSupportOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(UiScale.s(20)),
        decoration: BoxDecoration(
          color: const Color(0xFF1A2942),
          borderRadius: BorderRadius.circular(UiScale.s(20)),
          border: Border.all(
            color: const Color(0xFF2D4A7C),
            width: UiScale.s(1.5),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(UiScale.s(10)),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(UiScale.s(10)),
              ),
              child: Icon(icon, color: Colors.white, size: UiScale.s(22)),
            ),
            SizedBox(width: UiScale.s(16)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: UiScale.s(15),
                    ),
                  ),
                  SizedBox(height: UiScale.s(4)),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.6),
                      fontSize: UiScale.s(12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
