import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';
import '../controllers/main_app_controller.dart';
import 'custom_bottom_navigation.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/oracle/presentation/pages/oracle_page.dart';
import '../../features/oracle/presentation/controllers/oracle_controller.dart';
import '../../features/gratitude/presentation/pages/gratitude_page.dart';
import '../../features/profile/presentation/pages/public_profile_page.dart';
import '../../features/twelve_step_alchemy/presentation/pages/twelve_step_alchemy_page.dart';
import '../../features/reading_hub/presentation/pages/reading_hub_page.dart';

class MainAppWidget extends StatelessWidget {
  const MainAppWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(MainAppController());

    // Handle initial index from arguments - default to Home tab (0) if not specified
    final arguments = Get.arguments as Map<String, dynamic>?;
    final focusPostId = arguments?['focusPostId'] as String?;
    final initialIndex = arguments != null && arguments.containsKey('initialIndex')
        ? arguments['initialIndex'] as int
        : 0; // Default to Home tab

    if (initialIndex >= 0 && initialIndex < 4) {
      // Avoid mutating reactive tab state on every rebuild.
      if (controller.currentTabIndex.value != initialIndex) {
        controller.changeTab(initialIndex);
      }

      // If navigating to Oracle with memory data, pass it to Oracle controller
      final memoryData = arguments?['memoryData'];
      if (initialIndex == 1 && memoryData != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          try {
            final oracleController = Get.find<OracleController>();
            oracleController.setMemoryData(memoryData);
          } catch (_) {
            // OracleController not found yet, that's okay.
          }
        });
      }
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      extendBody: true,
      body: Obx(
        () => _buildCurrentPage(controller.currentTabIndex.value, focusPostId),
      ),
      bottomNavigationBar: Obx(
        () => CustomBottomNavigation(
          currentIndex: controller.currentTabIndex.value,
          onTap: controller.changeTab,
        ),
      ),
    );
  }

  Widget _buildCurrentPage(int index, String? focusPostId) {
    switch (index) {
      case 0:
        return const HomePage();
      case 1:
        return const OraclePage();
      case 2:
        return GratitudePage(focusPostId: focusPostId);
      case 3:
        return const PublicProfilePage();
      default:
        return const HomePage();
    }
  }
}
