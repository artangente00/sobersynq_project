import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import 'package:sober_synq/core/models/meditation_models.dart';

class MeditationController extends GetxController {
  final scrollController = ScrollController();

  // Observable state
  final activeCategory = 'guided'.obs;
  final Rx<MeditationVideo?> currentVideo = Rx<MeditationVideo?>(null);

  // WebView controller (so we can load a new video without recreating the widget)
  InAppWebViewController? webViewController;

  // Categories
  final categories = MeditationLibrary.categories;

  // All videos map
  final allVideos = MeditationLibrary.getAllVideos();

  @override
  void onInit() {
    super.onInit();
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

  List<MeditationVideo> get currentVideos {
    return allVideos[activeCategory.value] ?? [];
  }

  void setActiveCategory(String categoryId) {
    activeCategory.value = categoryId;

    final videos = allVideos[categoryId];
    if (videos != null && videos.isNotEmpty) {
      playVideo(videos[0]); // <- use playVideo so player updates too
    }
  }

  void playVideo(MeditationVideo video) {
    currentVideo.value = video;

    // IMPORTANT: tell the existing webview to load the new url
    webViewController?.loadUrl(
      urlRequest: URLRequest(url: WebUri(getBunnyEmbedUrl(video.id))),
    );

    if (scrollController.hasClients) {
      scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  String getBunnyEmbedUrl(String videoId) {
    final libraryId = MeditationLibrary.bunnyLibraryId;
    return 'https://iframe.mediadelivery.net/embed/$libraryId/$videoId?autoplay=true&preload=true&responsive=true&muted=false';
  }

  String getBunnyThumbnailUrl(String videoId) {
    final libraryId = MeditationLibrary.bunnyLibraryId;
    // Bunny Stream thumbnail URL format
    // Try multiple thumbnail formats for compatibility
    return 'https://vz-$libraryId.b-cdn.net/$videoId/thumbnail.jpg';
  }

  /// Alternative thumbnail URL using the video delivery network
  String getBunnyThumbnailUrlAlt(String videoId) {
    final libraryId = MeditationLibrary.bunnyLibraryId;
    // Alternative format using iframe.mediadelivery.net
    return 'https://video.bunnycdn.com/play/$libraryId/$videoId/thumbnail.jpg';
  }

  /// Get thumbnail with specific timestamp (in seconds)
  String getBunnyThumbnailAtTime(String videoId, {int seconds = 5}) {
    final libraryId = MeditationLibrary.bunnyLibraryId;
    return 'https://vz-$libraryId.b-cdn.net/$videoId/thumbnail_$seconds.jpg';
  }
}
