import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:get/get.dart';

import '../../models/scholarship_video.dart';
import '../../models/user_credits.dart';
import '../../services/scholarship_service.dart';

class ScholarshipHomeController extends GetxController {
  ScholarshipHomeController({ScholarshipService? service})
    : _service = service ?? ScholarshipService();

  final ScholarshipService _service;

  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  final RxList<ScholarshipVideo> videos = <ScholarshipVideo>[].obs;
  final Rx<UserCredits?> credits = Rx<UserCredits?>(null);
  final RxInt remainingToday = 0.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final data = await _service.getHome();
      videos.assignAll(data.videos);
      credits.value = data.credits;
      remainingToday.value = data.remainingToday;
    } catch (e) {
      if (e is FirebaseFunctionsException &&
          (e.code == 'not-found' || e.code == 'unimplemented')) {
        errorMessage.value =
            'Scholarship backend is not deployed. Deploy Cloud Functions to enable videos.';
      } else if (e is FirebaseFunctionsException &&
          e.code == 'unauthenticated') {
        errorMessage.value =
            'Scholarship backend rejected the request (UNAUTHENTICATED). If App Check enforcement is ON, add your App Check debug token in Firebase Console (App Check → Debug tokens), or run locally with `--dart-define=APP_CHECK_DEBUG=true`. Also confirm you are signed in.';
      } else if (e is StateError && e.message == 'Not signed in.') {
        errorMessage.value =
            'Your session was not recognized by the scholarship backend. Try signing out and back in.';
      } else {
        errorMessage.value =
            'Failed to load scholarship videos. Please try again.';
      }
      if (kDebugMode) {
        // ignore: avoid_print
        print('[Scholarship] getHome failed: $e');
      }
      Get.snackbar(
        'Scholarship',
        errorMessage.value,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.85),
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }
}
