import 'package:get/get.dart';
import '../../routes/app_routes.dart';

class MainAppController extends GetxController {
  final RxInt currentTabIndex = 0.obs;

  // List of main tab routes (aligned with bottom nav indexes)
  final List<String> tabRoutes = [
    AppRoutes.home, // 0 → Home
    AppRoutes.soberMatch, // 1 → Sober Match
    AppRoutes.oracle, // 2 → Oracle
    AppRoutes.gratitude, // 3 → Gratitude
    AppRoutes.profile, // 4 → Settings/Profile
  ];

  void changeTab(int index) {
    if (index >= 0 && index < tabRoutes.length) {
      currentTabIndex.value = index;
    }
  }

  void navigateToTab(int index) {
    changeTab(index);
  }

  void navigateToHome() {
    changeTab(0);
  }

  // 🔁 sober match
  void navigateToSoberMatch() {
    changeTab(1);
  }

  void navigateToOracle() {
    changeTab(2);
  }

  void navigateToGratitude() {
    changeTab(3);
  }

  void navigateToProfile() {
    changeTab(4);
  }

  String get currentRoute {
    return tabRoutes[currentTabIndex.value];
  }

  bool isCurrentTab(int index) {
    return currentTabIndex.value == index;
  }
}
