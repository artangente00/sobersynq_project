import 'package:get/get.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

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

  @override
  void onInit() {
    super.onInit();
    _setupPushToken(); // 🔔 Setup FCM token when controller is created
  }

  // 🔔 Push notification token setup (integrated from your snippet)
  Future<void> _setupPushToken() async {
    final messaging = FirebaseMessaging.instance;
    final auth = FirebaseAuth.instance;
    final user = auth.currentUser;
    if (user == null) return;

    // Ask for notification permission (iOS + Android 13+)
    await messaging.requestPermission(alert: true, badge: true, sound: true);

    // Get the current token
    final token = await messaging.getToken();
    if (token == null) return;

    // Save it on the user doc
    await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
      'fcmToken': token,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // Handle token refresh
    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
      final refreshedUser = FirebaseAuth.instance.currentUser;
      if (refreshedUser == null) return;

      FirebaseFirestore.instance.collection('users').doc(refreshedUser.uid).set(
        {'fcmToken': newToken, 'updatedAt': FieldValue.serverTimestamp()},
        SetOptions(merge: true),
      );
    });
  }

  // ───── Navigation helpers ─────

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
