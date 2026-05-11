import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:confetti/confetti.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/firebase_auth_service.dart';
import '../../../../core/services/firestore_service.dart';
import '../../../../core/controllers/main_app_controller.dart';
import '../../../../routes/app_routes.dart';
import '../../../frequency/presentation/controllers/frequency_controller.dart';
import '../../../countdown/presentation/controllers/countdown_controller.dart';
import '../../../meetings/presentation/pages/meetings_list_page.dart';
import '../../../gratitude/presentation/pages/single_gratitude_post_page.dart';

enum CelebrationType { none, month, year }

class HomeController extends GetxController {
  final FirebaseAuthService _authService = FirebaseAuthService();
  final FirestoreService _firestoreService = Get.find<FirestoreService>();

  final RxInt currentNavigationIndex = 0.obs;
  final RxString userName = ''.obs;

  final RxString dailyFrequencyCode = 'I am worthy of love and peace'.obs;
  final RxString dailyQuote =
      'Every moment is a fresh beginning. Your past does not define your future - your choices do.'
          .obs;
  final RxString dailyQuoteAuthor = 'Anonymous'.obs;

  // ✅ Notifications
  final RxInt notificationCount = 0.obs;
  final RxList<AppNotification> notifications = <AppNotification>[].obs;
  StreamSubscription? _notificationsSub;
  StreamSubscription<User?>? _authSub;

  // ✅ Celebration (Monthly Confetti / Yearly Balloons)
  final Rx<CelebrationType> celebrationType = CelebrationType.none.obs;
  final RxInt celebrationId = 0.obs; // increments to retrigger balloon overlay
  late final ConfettiController monthConfetti;

  int _lastCelebratedMonth = 0;
  int _lastCelebratedYear = 0;

  @override
  void onInit() {
    super.onInit();

    monthConfetti = ConfettiController(duration: const Duration(seconds: 2));

    _loadUserData();
    _loadDailyContent();
    _initializeCountdownController();

    // ✅ Old controller feature
    _bindAuthAndNotifications();

    // ✅ New controller feature
    _setupSobrietyOnboardingReminder();

    // ✅ Celebration trigger watcher
    _bindCelebrations();
  }

  void _initializeCountdownController() {
    try {
      Get.find<CountdownController>();
    } catch (_) {
      Get.put(CountdownController());
    }
  }

  void _loadUserData() {
    final user = _authService.currentUser;
    if (user != null) {
      userName.value =
          user.displayName ?? user.email?.split('@').first ?? 'Soul Warrior';
    }
  }

  void _loadDailyContent() {
    try {
      final frequencyController = Get.find<FrequencyController>();
      dailyFrequencyCode.value = frequencyController.todayFrequencyCode.value;
    } catch (e) {
      // keep default
      // ignore: avoid_print
      print('Frequency controller not available: $e');
    }
  }

  // Get countdown controller to access real sobriety data
  CountdownController? get countdownController {
    try {
      return Get.find<CountdownController>();
    } catch (_) {
      return null;
    }
  }

  // ─────────────────────────────────────────────────────────────
  // 🎉 Celebration binding (Monthly Confetti / Yearly Balloons)
  // ─────────────────────────────────────────────────────────────
  void _bindCelebrations() {
    final countdown = countdownController;
    if (countdown == null) return;

    // Watch totalDays changes
    ever<int>(countdown.totalDays, (totalDays) {
      final hasDate = countdown.hasSobrietyDate.value;
      if (!hasDate) return;

      final months = (totalDays / 30).floor(); // milestone months
      final years = (totalDays / 365).floor(); // milestone years

      // Year milestone first (priority)
      if (years >= 1 && years != _lastCelebratedYear && totalDays % 365 == 0) {
        _lastCelebratedYear = years;
        _triggerYearCelebration();
        return;
      }

      // Month milestone
      if (months >= 1 &&
          months != _lastCelebratedMonth &&
          totalDays % 30 == 0) {
        _lastCelebratedMonth = months;
        _triggerMonthCelebration();
      }
    });
  }

  void _triggerMonthCelebration() {
    celebrationType.value = CelebrationType.month;

    // play confetti
    monthConfetti.stop();
    monthConfetti.play();

    // auto-clear overlay after animation
    Future.delayed(const Duration(seconds: 2), () {
      if (celebrationType.value == CelebrationType.month) {
        celebrationType.value = CelebrationType.none;
      }
    });
  }

  void _triggerYearCelebration() {
    celebrationType.value = CelebrationType.year;
    celebrationId.value++; // forces Balloon overlay rebuild

    // auto-clear overlay after animation
    Future.delayed(const Duration(milliseconds: 4500), () {
      if (celebrationType.value == CelebrationType.year) {
        celebrationType.value = CelebrationType.none;
      }
    });
  }

  // ─────────────────────────────────────────────────────────────
  // SOBRIETY ONBOARDING REMINDER
  // ─────────────────────────────────────────────────────────────
  void _setupSobrietyOnboardingReminder() async {
    await Future.delayed(const Duration(milliseconds: 300));

    final countdown = countdownController;
    if (countdown == null) return;

    ever<bool>(countdown.hasSobrietyDate, (hasDate) {
      if (!hasDate) {
        Future.delayed(const Duration(milliseconds: 600), () {
          Get.snackbar(
            "Set Your Sobriety Date",
            "Tap the Sobriety Journey card to begin tracking your clean days.",
            snackPosition: SnackPosition.TOP,
            backgroundColor: const Color(0xFF8B5CF6),
            colorText: Colors.white,
            duration: const Duration(seconds: 4),
          );
        });
      }
    });

    if (countdown.hasSobrietyDate.value == false) {
      Future.delayed(const Duration(milliseconds: 600), () {
        Get.snackbar(
          "Welcome to SOBERSYNQ",
          "Tap the Sobriety Journey card to start tracking your recovery.",
          snackPosition: SnackPosition.TOP,
          backgroundColor: const Color(0xFF8B5CF6),
          colorText: Colors.white,
        );
      });
    }
  }

  // ─────────────────────────────────────────────────────────────
  // NOTIFICATIONS
  // ─────────────────────────────────────────────────────────────
  void _bindAuthAndNotifications() {
    final user = _authService.currentUser;
    if (user != null) {
      _listenToNotifications(user.uid);
    }

    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      _notificationsSub?.cancel();
      notifications.clear();
      notificationCount.value = 0;

      if (user != null) {
        _listenToNotifications(user.uid);
      }
    });
  }

  void _listenToNotifications(String uid) {
    _notificationsSub = _firestoreService
        .streamUserNotifications(uid, limit: 50)
        .listen((snapshot) {
          final mapped = snapshot.docs.map((doc) {
            // ✅ data() can be nullable depending on snapshot type — handle safely
            final raw = doc.data();
            final data = (raw is Map<String, dynamic>)
                ? raw
                : (raw as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};

            final createdAt = data['createdAt'];
            DateTime createdAtDt;
            if (createdAt is Timestamp) {
              createdAtDt = createdAt.toDate();
            } else if (createdAt is DateTime) {
              createdAtDt = createdAt;
            } else {
              createdAtDt = DateTime.now();
            }

            return AppNotification(
              id: doc.id,
              title: (data['title'] ?? '').toString(),
              body: (data['body'] ?? '').toString(),
              type: (data['type'] ?? '').toString(),
              read: data['read'] == true,
              createdAt: createdAtDt,
              data:
                  (data['data'] as Map?)?.cast<String, dynamic>() ??
                  <String, dynamic>{},
            );
          }).toList();

          mapped.sort((a, b) => b.createdAt.compareTo(a.createdAt));

          notifications.assignAll(mapped);
          notificationCount.value = mapped.where((n) => n.read == false).length;
        });
  }

  Future<void> markAllNotificationsRead() async {
    final user = _authService.currentUser;
    if (user == null) return;
    await _firestoreService.markNotificationsRead(user.uid);

    final updated = notifications
        .map(
          (n) => AppNotification(
            id: n.id,
            title: n.title,
            body: n.body,
            type: n.type,
            read: true,
            createdAt: n.createdAt,
            data: n.data,
          ),
        )
        .toList(growable: false);

    notifications.assignAll(updated);
    notificationCount.value = 0;
  }

  // ─────────────────────────────────────────────────────────────
  // DATA GETTERS
  // ─────────────────────────────────────────────────────────────
  int get daysClean => countdownController?.days.value ?? 0;

  String get formattedTimeDisplay =>
      countdownController?.getFormattedTimeDisplay() ?? 'Today';

  String get currentBadge =>
      countdownController?.currentBadge.value ?? 'badge1';

  String get shieldStatus =>
      countdownController?.shieldStatus.value ?? 'Protected & Strong';

  String get shieldDescription =>
      countdownController?.shieldDescription.value ?? 'Energetic Shield Active';

  bool get isShieldActive => countdownController?.isShieldActive.value ?? true;

  int get unreadDirectMessages =>
      notifications.where((n) => n.type == 'direct_message' && !n.read).length;

  // ─────────────────────────────────────────────────────────────
  // NAV + QUICK ACTIONS
  // ─────────────────────────────────────────────────────────────
  void onNavigationTap(int index) {
    currentNavigationIndex.value = index;
    try {
      final mainController = Get.find<MainAppController>();
      mainController.changeTab(index);
    } catch (_) {}
  }

  void onActivateFrequencyCode() => Get.toNamed(AppRoutes.frequency);

  void onStartOracleConversation() {
    try {
      final mainController = Get.find<MainAppController>();
      mainController.changeTab(2);
    } catch (_) {
      Get.offAllNamed('/home', arguments: {'initialIndex': 2});
    }
  }

  void onWriteGratitudeEntry() {
    try {
      final mainController = Get.find<MainAppController>();
      mainController.changeTab(3);
    } catch (_) {
      Get.offAllNamed('/home', arguments: {'initialIndex': 3});
    }
  }

  void onQuickAccessTap(String feature) {
    switch (feature) {
      case 'frequency':
        Get.toNamed(AppRoutes.frequency);
        break;
      case 'memory':
        Get.toNamed(AppRoutes.memory);
        break;
      case 'emergency':
        Get.toNamed(AppRoutes.emergency);
        break;
      case 'steps':
        Get.toNamed(AppRoutes.twelveStepAlchemy);
        break;
      case 'oracle':
        onStartOracleConversation();
        break;
      case 'gratitude':
        onWriteGratitudeEntry();
        break;
      case 'soberSignal':
        onOpenSoberSignal();
        break;
    }
  }

  void onOpenElectricCourtCards() {
    Get.to(() => const MeetingsListPage());
  }

  void onOpenSoberSignal() {
    Get.toNamed(AppRoutes.soberSignal);
  }

  void onOpenTwelveStepAlchemy() {
    Get.toNamed(AppRoutes.twelveStepAlchemy);
  }

  void onOpenNightlyReflection() {
    Get.toNamed(AppRoutes.nightlyReflection);
  }

  // ─────────────────────────────────────────────────────────────
  // HEADER ACTIONS
  // ─────────────────────────────────────────────────────────────
  void onNotificationsTap() {
    final countdown = countdownController;

    if (countdown != null && !countdown.hasSobrietyDate.value) {
      Get.snackbar(
        "You're almost set!",
        "Tap the Sobriety Journey card to enter your sobriety date.",
        snackPosition: SnackPosition.TOP,
        backgroundColor: const Color(0xFF8B5CF6),
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
      );
      return;
    }

    // ✅ Make sure this exists (fixes your error)
    onOpenNotifications();
  }

  void onProfileTap() {
    Get.toNamed(AppRoutes.profile);
  }

  // ✅ THIS METHOD MUST EXIST (your screenshot error complained about it)
  void onOpenNotifications() {
    final context = Get.context;
    if (context == null) return;

    Get.bottomSheet(
      SizedBox(
        height: MediaQuery.of(context).size.height * 0.96,
        width: double.infinity,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: const BoxDecoration(
            color: Color(0xFF0E0E0E),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: true,
            child: Obx(() {
              final now = DateTime.now();

              final friendRequests = notifications
                  .where((n) => n.type == 'friend_request')
                  .toList();

              final generalNotifications =
                  notifications
                      .where((n) => n.type != 'friend_request')
                      .toList()
                    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

              final useBuckets = generalNotifications.length > 5;

              final last7 = useBuckets
                  ? generalNotifications
                        .where((n) => now.difference(n.createdAt).inDays < 7)
                        .toList()
                  : <AppNotification>[];

              final last30 = useBuckets
                  ? generalNotifications.where((n) {
                      final days = now.difference(n.createdAt).inDays;
                      return days >= 7 && days < 30;
                    }).toList()
                  : <AppNotification>[];

              final earlier = useBuckets
                  ? generalNotifications
                        .where((n) => now.difference(n.createdAt).inDays >= 30)
                        .toList()
                  : <AppNotification>[];

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                        ),
                        onPressed: Get.back,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Notifications',
                        style: AppTheme.bodyMedium.copyWith(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: notifications.isEmpty
                            ? null
                            : markAllNotificationsRead,
                        child: const Text('Mark all read'),
                      ),
                    ],
                  ),
                  if (friendRequests.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _buildFriendRequestsCard(friendRequests),
                  ],
                  const SizedBox(height: 8),
                  Expanded(
                    child: notifications.isEmpty
                        ? Center(
                            child: Text(
                              'No notifications yet',
                              style: AppTheme.bodyMedium.copyWith(
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          )
                        : SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (generalNotifications.isEmpty) ...[
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 24,
                                    ),
                                    child: Text(
                                      'Nothing new to show yet.',
                                      style: AppTheme.bodyMedium.copyWith(
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ),
                                ] else if (!useBuckets) ...[
                                  ...generalNotifications.map(
                                    _buildNotificationTile,
                                  ),
                                ] else ...[
                                  if (last7.isNotEmpty) ...[
                                    _sectionHeader('Last 7 days'),
                                    ...last7.map(_buildNotificationTile),
                                    const SizedBox(height: 14),
                                  ],
                                  if (last30.isNotEmpty) ...[
                                    _sectionHeader('Last 30 days'),
                                    ...last30.map(_buildNotificationTile),
                                    const SizedBox(height: 14),
                                  ],
                                  if (earlier.isNotEmpty) ...[
                                    _sectionHeader('Earlier'),
                                    ...earlier.map(_buildNotificationTile),
                                  ],
                                ],
                              ],
                            ),
                          ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  Widget _sectionHeader(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        label,
        style: AppTheme.bodyMedium.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildFriendRequestsCard(List<AppNotification> requests) {
    final unread = requests.any((n) => !n.read);
    final count = requests.length;

    return GestureDetector(
      onTap: () => Get.toNamed(AppRoutes.friendRequests),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1E1B2E), Color(0xFF0F0F17)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Row(
          children: [
            Stack(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF2B1F4E),
                    border: Border.all(
                      color: AppTheme.accentPurple.withOpacity(0.4),
                    ),
                  ),
                  child: const Icon(
                    Icons.group_add_rounded,
                    color: Colors.white,
                  ),
                ),
                if (unread)
                  const Positioned(
                    right: 2,
                    top: 2,
                    child: SizedBox(
                      width: 10,
                      height: 10,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.blueAccent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Friend requests',
                    style: AppTheme.bodyMedium.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    count == 1
                        ? requests.first.body
                        : '$count people want to connect with you.',
                    style: AppTheme.bodyMedium.copyWith(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.white.withOpacity(0.8),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationTile(AppNotification item) {
    final visuals = _visualForType(item.type);
    final isUnread = !item.read;

    return GestureDetector(
      onTap: () => _openNotification(item),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isUnread
              ? AppTheme.buttonColor.withOpacity(0.14)
              : AppTheme.surfaceColor.withOpacity(0.65),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isUnread
                ? AppTheme.accentPurple.withOpacity(0.35)
                : Colors.white.withOpacity(0.06),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    visuals.color.withOpacity(0.9),
                    visuals.color.withOpacity(0.6),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: visuals.color.withOpacity(0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(visuals.icon, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: AppTheme.bodyMedium.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.body,
                    style: AppTheme.bodyMedium.copyWith(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _formatRelativeTime(item.createdAt),
                    style: AppTheme.caption.copyWith(
                      color: AppTheme.textSecondary.withOpacity(0.8),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            if (item.type == 'direct_message')
              Container(
                margin: const EdgeInsets.only(left: 8, top: 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.12)),
                ),
                child: const Text(
                  'Message',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
            else if (isUnread)
              Container(
                margin: const EdgeInsets.only(left: 8, top: 8),
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: Colors.blueAccent,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }

  _NotificationVisual _visualForType(String type) {
    switch (type) {
      case 'friend_request':
        return const _NotificationVisual(
          icon: Icons.person_add_alt_1_rounded,
          color: Colors.blueAccent,
        );
      case 'direct_message':
        return _NotificationVisual(
          icon: Icons.mail_outline_rounded,
          color: AppTheme.accentPurple,
        );
      case 'gratitude_comment':
        return _NotificationVisual(
          icon: Icons.chat_bubble_outline_rounded,
          color: Colors.tealAccent,
        );
      case 'gratitude_like':
        return const _NotificationVisual(
          icon: Icons.favorite_border_rounded,
          color: Colors.pinkAccent,
        );
      case 'sponsor_link':
        return const _NotificationVisual(
          icon: Icons.diversity_3_rounded,
          color: Colors.orangeAccent,
        );
      case 'lineage_tag':
        return const _NotificationVisual(
          icon: Icons.sell_rounded,
          color: Colors.lightBlueAccent,
        );
      default:
        return _NotificationVisual(
          icon: Icons.notifications_active_outlined,
          color: AppTheme.buttonColor,
        );
    }
  }

  String _formatRelativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    if (diff.inDays < 30) return '${(diff.inDays / 7).floor()}w';
    return '${(diff.inDays / 30).floor()}mo';
  }

  String _extractPostId(Map<String, dynamic> data) {
    const keys = ['postId', 'post_id', 'gratitudePostId', 'sourceId'];
    for (final key in keys) {
      final raw = data[key];
      if (raw == null) continue;
      final value = raw.toString();
      if (value.isNotEmpty) return value;
    }
    return '';
  }

  void _openNotification(AppNotification notification) {
    final user = _authService.currentUser;

    if (user != null && !notification.read) {
      _firestoreService.markNotificationsRead(user.uid, ids: [notification.id]);
    }

    final postId = _extractPostId(notification.data);
    if (postId.isNotEmpty) {
      Get.back();
      Future.delayed(const Duration(milliseconds: 120), () {
        Get.to(
          () => SingleGratitudePostPage(
            postId: postId,
            onClose: onOpenNotifications,
          ),
        );
      });
      return;
    }

    if (notification.type == 'friend_request' &&
        notification.data.containsKey('fromUid')) {
      Get.toNamed(AppRoutes.friendRequests);
    } else if (notification.type == 'direct_message' &&
        notification.data.containsKey('fromUid')) {
      Get.toNamed(
        AppRoutes.directMessage,
        arguments: {
          'peerUid': notification.data['fromUid'],
          'peerName': notification.data['fromName'] ?? notification.title,
        },
      );
    }
  }

  @override
  void onClose() {
    _notificationsSub?.cancel();
    _authSub?.cancel();
    monthConfetti.dispose();
    super.onClose();
  }
}

class AppNotification {
  AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.read,
    required this.createdAt,
    required this.data,
  });

  final String id;
  final String title;
  final String body;
  final String type;
  final bool read;
  final DateTime createdAt;
  final Map<String, dynamic> data;
}

class _NotificationVisual {
  const _NotificationVisual({required this.icon, required this.color});

  final IconData icon;
  final Color color;
}
