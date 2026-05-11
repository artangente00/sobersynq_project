import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:sober_synq/routes/app_routes.dart';
import '../../../../core/widgets/custom_background.dart';
import '../../../../core/utils/ui_scale.dart'; // ✅ UiScale
import '../controllers/profile_controller.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ProfileController());

    return Scaffold(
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
                _buildHeader(controller, context),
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
    );
  }

  Widget _buildHeader(ProfileController controller, BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: () {
            // Close any overlays first
            Get.closeAllSnackbars();

            // Try Navigator first, fallback to Get.back()
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Get.back();
            }
          },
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

  // ✅ FIXED: Use Stack so the edit button doesn't squeeze the Row and cause overflow
  Widget _buildProfileCard(ProfileController controller) {
    return Container(
      padding: EdgeInsets.all(UiScale.s(2)),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(UiScale.s(24)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFC95C),
            Color(0xFFF39B2C),
            Color(0xFF8D5A1A),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFB74D).withOpacity(0.3),
            blurRadius: UiScale.s(18),
            spreadRadius: UiScale.s(1.5),
          ),
        ],
      ),
      child: Container(
        padding: EdgeInsets.all(UiScale.s(16)),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(UiScale.s(22)),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1D2032), Color(0xFF151B2A)],
          ),
        ),
        child: Stack(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Obx(() {
                  final photoUrl = controller.profilePhotoUrl.value;
                  final hasPhoto = photoUrl != null && photoUrl.isNotEmpty;
                  return Container(
                    width: UiScale.s(78),
                    height: UiScale.s(78),
                    padding: EdgeInsets.all(UiScale.s(2)),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFD98A), Color(0xFFEEA73F)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFFB74D).withOpacity(0.32),
                          blurRadius: UiScale.s(10),
                        ),
                      ],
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
                SizedBox(width: UiScale.s(14)),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: UiScale.s(38)),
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
                              fontSize: UiScale.s(20),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        SizedBox(height: UiScale.s(2)),
                        Obx(
                          () => Text(
                            controller.userBio.value.isNotEmpty
                                ? controller.userBio.value
                                : 'Spiritual Growth Journey',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.82),
                              fontSize: UiScale.s(13),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        SizedBox(height: UiScale.s(6)),
                        Row(
                          children: [
                            Container(
                              width: UiScale.s(8),
                              height: UiScale.s(8),
                              decoration: const BoxDecoration(
                                color: Color(0xFF7CFF58),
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
                                    color: Colors.white.withOpacity(0.72),
                                    fontSize: UiScale.s(12),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: UiScale.s(8)),
                        Obx(
                          () => GestureDetector(
                            onTap: () => Get.toNamed(AppRoutes.paywall),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: UiScale.s(10),
                                vertical: UiScale.s(5),
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(UiScale.s(999)),
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF3A2A09), Color(0xFF241A05)],
                                ),
                                border: Border.all(
                                  color: const Color(0xFFFFC55A).withOpacity(0.78),
                                ),
                              ),
                              child: Wrap(
                                spacing: UiScale.s(5),
                                runSpacing: UiScale.s(2),
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Icon(
                                    Icons.diamond_rounded,
                                    size: UiScale.s(12),
                                    color: const Color(0xFFFFC44A),
                                  ),
                                  Text(
                                    controller.isPremium
                                        ? 'PREMIUM'
                                        : 'FREE PLAN',
                                    style: TextStyle(
                                      color: const Color(0xFFFFC44A),
                                      fontSize: UiScale.s(11),
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                  if (controller.isPremium)
                                    Text(
                                      '• Expires on ${controller.subscriptionExpiryDateLabel}',
                                      style: TextStyle(
                                        color: const Color(0xFFFFC44A)
                                            .withOpacity(0.9),
                                        fontSize: UiScale.s(10),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              top: UiScale.s(2),
              right: UiScale.s(2),
              child: GestureDetector(
                onTap: controller.navigateToEditProfile,
                child: Container(
                  width: UiScale.s(28),
                  height: UiScale.s(28),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.12),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withOpacity(0.18)),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.edit_outlined,
                    color: const Color(0xFFFFD483),
                    size: UiScale.s(14),
                  ),
                ),
              ),
            ),
          ],
        ),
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
    return Obx(
      () => GestureDetector(
        onTap: controller.isSubscriptionLoading
            ? null
            : () {
                // Always go to paywall - premium users can manage/cancel their subscription
                Get.toNamed(AppRoutes.paywall);
              },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(UiScale.s(20)),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Image.asset(
                'assets/animations/GIF.gif',
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) {
                  return Container(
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
                    child: Text(
                      'Premium promo GIF not found at assets/animations/GIF.gif',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: UiScale.s(13),
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  );
                },
              ),
              if (controller.isSubscriptionLoading)
                Container(
                  color: Colors.black.withOpacity(0.28),
                  alignment: Alignment.center,
                  child: SizedBox(
                    height: UiScale.s(26),
                    width: UiScale.s(26),
                    child: const CircularProgressIndicator(
                      strokeWidth: 2.4,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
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
        height: UiScale.s(165),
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
            // ✅ FIX: Added fixed height container for subtitle
            SizedBox(
              height: UiScale.s(32), // Fixed height to accommodate 2 lines
              child: Text(
                subtitle,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.6),
                  fontSize: UiScale.s(11),
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSupportSection(ProfileController controller) {
    return Column(
      children: [
        Obx(
          () => _buildSupportToggleOption(
            icon: Icons.auto_awesome_outlined,
            title: 'Show Your Whole Journey',
            subtitle: 'Display cumulative recovery time on the Home card',
            value: controller.showWholeJourneyClock.value,
            onChanged: controller.setShowWholeJourneyClock,
          ),
        ),
        SizedBox(height: UiScale.s(16)),
        _buildSupportOption(
          icon: Icons.shield_outlined,
          title: 'Privacy Policy',
          subtitle: 'How We Protect Your Data',
          onTap: controller.navigateToPrivacyPolicy,
        ),
        SizedBox(height: UiScale.s(16)),
        _buildSupportOption(
          icon: Icons.description_outlined,
          title: 'EULA',
          subtitle: 'End User License Agreement',
          onTap: controller.navigateToEula,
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
          icon: Icons.refresh_outlined,
          title: 'Reset Grok Consent',
          subtitle: 'Show Grok AI consent dialog again',
          onTap: controller.resetGrokConsent,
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

  Widget _buildSupportToggleOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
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
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: const Color(0xFF00D2FF),
          ),
        ],
      ),
    );
  }
}
