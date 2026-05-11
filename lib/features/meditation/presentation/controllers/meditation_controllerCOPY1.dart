import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:sober_synq/core/models/meditation_models.dart';

class MeditationController extends GetxController {
  final scrollController = ScrollController();

  // Observable state
  final activeCategory = 'guided'.obs;
  final Rx<MeditationVideo?> currentVideo = Rx<MeditationVideo?>(null);

  // Categories
  final categories = MeditationLibrary.categories;

  // All videos map
  final allVideos = MeditationLibrary.getAllVideos();

  @override
  void onInit() {
    super.onInit();
    // Load first video of the default category
    final defaultVideos = allVideos['guided']!;
    if (defaultVideos.isNotEmpty) {
      currentVideo.value = defaultVideos[0];
    }
  }

  @override
  void onClose() {
    scrollController.dispose();
    super.onClose();
  }

  // Get videos for current category
  List<MeditationVideo> get currentVideos {
    return allVideos[activeCategory.value] ?? [];
  }

  // Set active category
  void setActiveCategory(String categoryId) {
    activeCategory.value = categoryId;

    // Load first video of new category
    final videos = allVideos[categoryId];
    if (videos != null && videos.isNotEmpty) {
      currentVideo.value = videos[0];
    }
  }

  // Play selected video
  void playVideo(MeditationVideo video) {
    currentVideo.value = video;

    // Scroll to top to show player
    if (scrollController.hasClients) {
      scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  // Generate Bunny.net embed URL
  String getBunnyEmbedUrl(String videoId) {
    final libraryId = MeditationLibrary.bunnyLibraryId;
    return 'https://iframe.mediadelivery.net/embed/$libraryId/$videoId?autoplay=true&preload=true&responsive=true&muted=false';
  }

  // Generate Bunny.net thumbnail URL
  String getBunnyThumbnailUrl(String videoId) {
    final libraryId = MeditationLibrary.bunnyLibraryId;
    return 'https://vz-$libraryId.b-cdn.net/$videoId/thumbnail.jpg';
  }
}
