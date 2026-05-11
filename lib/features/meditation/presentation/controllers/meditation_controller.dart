import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import 'package:sober_synq/core/models/meditation_models.dart';

class MeditationController extends GetxController {
  /// Hides Bunny Stream’s native control rows (`media-control-bar` / `bunny-media-control-bar`)
  /// so the in-app transport UI is the only chrome. Idempotent.
  static const String bunnyEmbedHideNativeControlsJs = r'''
(function(){
  var id='sober_synq_hide_bunny_controls';
  if(document.getElementById(id)) return;
  var s=document.createElement('style');
  s.id=id;
  s.textContent='media-control-bar,bunny-media-control-bar{display:none!important;visibility:hidden!important;height:0!important;max-height:0!important;opacity:0!important;pointer-events:none!important;overflow:hidden!important;}';
  (document.head||document.documentElement).appendChild(s);
})();
''';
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

    if (video.isMux) {
      webViewController?.loadData(
        data: getMuxPlayerHtml(video.muxPlaybackId!),
        baseUrl: WebUri('https://stream.mux.com'),
      );
    } else {
      webViewController?.loadUrl(
        urlRequest: URLRequest(url: WebUri(getBunnyEmbedUrl(video.id))),
      );
    }

    if (scrollController.hasClients) {
      scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  static String getMuxPlayerHtml(String playbackId) {
    final src = 'https://stream.mux.com/$playbackId.m3u8';
    return '''<!DOCTYPE html>
<html>
<head>
<meta name="viewport" content="width=device-width,initial-scale=1">
<style>
*{margin:0;padding:0;box-sizing:border-box}
html,body{width:100%;height:100%;background:#000;overflow:hidden}
video{width:100%;height:100%;object-fit:contain;display:block}
</style>
<script src="https://cdn.jsdelivr.net/npm/hls.js@1/dist/hls.min.js"></script>
</head>
<body>
<video id="player" autoplay playsinline></video>
<script>
(function(){
  var v=document.getElementById('player');
  var src='$src';
  if(typeof Hls!=='undefined'&&Hls.isSupported()){
    var hls=new Hls({startLevel:-1,autoStartLoad:true});
    hls.loadSource(src);
    hls.attachMedia(v);
    hls.on(Hls.Events.MANIFEST_PARSED,function(){v.play().catch(function(){});});
  }else if(v.canPlayType('application/vnd.apple.mpegurl')){
    v.src=src;
  }
})();
</script>
</body>
</html>''';
  }

  String getBunnyEmbedUrl(String videoId) {
    final libraryId = MeditationLibrary.bunnyLibraryId;
    // player.mediadelivery.net is the current Bunny embed host; chromecast/showSpeed off reduce extra icons.
    return 'https://player.mediadelivery.net/embed/$libraryId/$videoId'
        '?autoplay=true&preload=true&responsive=true&muted=false&chromecast=false&showSpeed=false';
  }

  /// Call after each embed load so control bars stay hidden if the player re-renders.
  static Future<void> hideBunnyNativePlayerChrome(
    InAppWebViewController controller,
  ) async {
    try {
      await controller.evaluateJavascript(
        source: bunnyEmbedHideNativeControlsJs,
      );
    } catch (_) {}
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
