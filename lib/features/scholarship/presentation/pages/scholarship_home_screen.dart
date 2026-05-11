import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart';
import '../../../../routes/app_routes.dart';
import '../controllers/scholarship_home_controller.dart';
import '../widgets/credit_balance_widget.dart';
import '../widgets/video_card.dart';

class ScholarshipHomeScreen extends StatelessWidget {
  const ScholarshipHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ScholarshipHomeController());

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0F172A), Color(0xFF581C87), Color(0xFF0F172A)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.all(UiScale.s(20)),
                child: Row(
                  children: [
                    InkWell(
                      onTap: () {
                        // Close any open overlays first
                        Get.closeAllSnackbars();

                        // Check if there's a page to go back to
                        if (Navigator.canPop(context)) {
                          Navigator.pop(context);
                        } else {
                          // Fallback: use Get.back with overlay closing
                          Get.back(closeOverlays: true);
                        }
                      },
                      child: Container(
                        padding: EdgeInsets.all(UiScale.s(8)),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.10),
                          borderRadius: BorderRadius.circular(UiScale.s(12)),
                        ),
                        child: Icon(
                          Icons.arrow_back_ios_new,
                          color: Colors.white,
                          size: UiScale.s(20),
                        ),
                      ),
                    ),
                    SizedBox(width: UiScale.s(12)),
                    Expanded(
                      child: Text(
                        'Scholarship',
                        style: AppTheme.headingLarge.copyWith(
                          fontSize: UiScale.s(26),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: controller.load,
                      child: Container(
                        padding: EdgeInsets.all(UiScale.s(10)),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.10),
                          borderRadius: BorderRadius.circular(UiScale.s(12)),
                        ),
                        child: Icon(
                          Icons.refresh,
                          color: Colors.white,
                          size: UiScale.s(20),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (kDebugMode)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: UiScale.s(20)),
                  child: StreamBuilder<User?>(
                    stream: FirebaseAuth.instance.authStateChanges(),
                    builder: (context, snap) {
                      final user =
                          snap.data ?? FirebaseAuth.instance.currentUser;
                      final uid = user?.uid;
                      final status = uid == null ? 'null' : uid;
                      return Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal: UiScale.s(12),
                          vertical: UiScale.s(10),
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(UiScale.s(14)),
                          color: Colors.black.withOpacity(0.20),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.12),
                          ),
                        ),
                        child: Text(
                          'DEBUG auth.uid: $status',
                          style: AppTheme.caption.copyWith(
                            color: Colors.white70,
                            fontSize: UiScale.s(12),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              if (kDebugMode) SizedBox(height: UiScale.s(12)),
              Expanded(
                child: Obx(() {
                  if (controller.isLoading.value) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF00E5FF),
                      ),
                    );
                  }

                  if (controller.errorMessage.value.isNotEmpty &&
                      controller.videos.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: EdgeInsets.all(UiScale.s(20)),
                        child: Text(
                          controller.errorMessage.value,
                          style: AppTheme.bodyMedium.copyWith(
                            color: Colors.white,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }

                  final credits = controller.credits.value;
                  return RefreshIndicator(
                    onRefresh: controller.load,
                    color: const Color(0xFF00E5FF),
                    child: ListView(
                      padding: EdgeInsets.symmetric(horizontal: UiScale.s(20)),
                      children: [
                        if (credits != null)
                          CreditBalanceWidget(credits: credits),
                        SizedBox(height: UiScale.s(12)),
                        Container(
                          padding: EdgeInsets.all(UiScale.s(14)),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(UiScale.s(16)),
                            color: Colors.white.withOpacity(0.06),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.12),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.today,
                                color: Colors.white70,
                                size: UiScale.s(20),
                              ),
                              SizedBox(width: UiScale.s(8)),
                              Expanded(
                                child: Text(
                                  'Remaining videos today: ${controller.remainingToday.value}',
                                  style: AppTheme.bodyMedium.copyWith(
                                    color: Colors.white.withOpacity(0.92),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: UiScale.s(14)),
                        Text(
                          'Available Videos',
                          style: AppTheme.bodyMedium.copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: UiScale.s(18),
                          ),
                        ),
                        SizedBox(height: UiScale.s(10)),
                        if (controller.videos.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.all(UiScale.s(14)),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                UiScale.s(16),
                              ),
                              color: Colors.white.withOpacity(0.06),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.12),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'No videos available yet.',
                                  style: AppTheme.bodyMedium.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                SizedBox(height: UiScale.s(6)),
                                Text(
                                  'Pull to refresh, or try again later.',
                                  style: AppTheme.caption.copyWith(
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                                if (kDebugMode) ...[
                                  SizedBox(height: UiScale.s(10)),
                                  Text(
                                    'DEBUG: Firestore collection `scholarship_videos` needs at least one document with `active: true` and a valid `videoUrl`.',
                                    style: AppTheme.caption.copyWith(
                                      color: Colors.white70,
                                      fontSize: UiScale.s(12),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ...controller.videos.map((v) {
                          return Padding(
                            padding: EdgeInsets.only(bottom: UiScale.s(12)),
                            child: VideoCard(
                              video: v,
                              onTap: () => Get.toNamed(
                                AppRoutes.scholarshipVideoPlayer,
                                arguments: <String, dynamic>{'videoId': v.id},
                              ),
                            ),
                          );
                        }),
                        SizedBox(height: UiScale.s(16)),
                      ],
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
