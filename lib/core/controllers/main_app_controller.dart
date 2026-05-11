import 'package:get/get.dart';

import '../../routes/app_routes.dart';

class MainAppController extends GetxController {
  final RxInt currentTabIndex = 0.obs;

  // List of main tab routes (aligned with bottom nav indexes)
  final List<String> tabRoutes = [
    AppRoutes.home,
    AppRoutes.oracle,
    AppRoutes.gratitude,
    AppRoutes.profile,
  ];

  void changeTab(int index) {
    if (index >= 0 && index < tabRoutes.length) {
      currentTabIndex.value = index;
    }
  }

  void navigateToTab(int index) => changeTab(index);
  void navigateToHome() => changeTab(0);
  void navigateToOracle() => changeTab(1);
  void navigateToGratitude() => changeTab(2);
  void navigateToProfile() => changeTab(3);

  String get currentRoute => tabRoutes[currentTabIndex.value];
  bool isCurrentTab(int index) => currentTabIndex.value == index;
}
