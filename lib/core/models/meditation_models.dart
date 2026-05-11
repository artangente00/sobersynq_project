import 'package:flutter/material.dart';

// ═══════════════════════════════════════════════════════════════════════════
// BUNNY.NET SETUP INSTRUCTIONS
// ═══════════════════════════════════════════════════════════════════════════
//
// STEP 1: Add Your Library ID
// -----------------------------
// 1. Log into https://panel.bunny.net
// 2. Go to Stream → Your Video Library
// 3. Copy your Library ID (e.g., "12345")
// 4. Replace 'YOUR_LIBRARY_ID' below with your actual ID
//
// STEP 2: Replace Video GUIDs
// -----------------------------
// 1. In Bunny.net, click on each video
// 2. Copy the Video GUID (looks like: abc123-def456-ghi789)
// 3. Replace each BUNNY_VIDEO_GUID_X below with your real GUID
// 4. Update titles, descriptions, and durations to match your videos
//
// STEP 3: Enable Embedding
// -------------------------
// 1. In Bunny.net Library Settings → Security
// 2. Enable "Allow embedding"
// 3. Set "Allowed referrers" to "*" (for testing) or your domain
//
// STEP 4: Test
// -------------
// 1. Save this file
// 2. Run: flutter run
// 3. Navigate to meditation page
// 4. Videos should play!
//
// ═══════════════════════════════════════════════════════════════════════════

class MeditationVideo {
  final String id;
  final String title;
  final String duration;
  final String description;
  final String? thumbnailUrl; // Optional custom thumbnail URL
  final String? muxPlaybackId; // Set for Mux-hosted videos

  const MeditationVideo({
    required this.id,
    required this.title,
    required this.duration,
    required this.description,
    this.thumbnailUrl,
    this.muxPlaybackId,
  });

  bool get isMux => muxPlaybackId != null;

  /// Get the thumbnail URL for this video.
  /// Mux: image.mux.com; Bunny CDN: vz-{pullZone}.b-cdn.net
  String getThumbnailUrl() {
    if (thumbnailUrl != null) return thumbnailUrl!;
    if (muxPlaybackId != null) {
      return 'https://image.mux.com/$muxPlaybackId/thumbnail.jpg';
    }
    return 'https://vz-${MeditationLibrary.bunnyPullZone}.b-cdn.net/$id/thumbnail.jpg';
  }

  /// Get the animated preview WebP URL (if available)
  String getPreviewUrl() {
    return 'https://vz-${MeditationLibrary.bunnyPullZone}.b-cdn.net/$id/preview.webp';
  }
}

class MeditationCategory {
  final String id;
  final String label;
  final IconData icon;
  final List<Color> gradientColors;

  const MeditationCategory({
    required this.id,
    required this.label,
    required this.icon,
    required this.gradientColors,
  });
}

class MeditationLibrary {
  // ═══════════════════════════════════════════════════════════════════
  // Bunny.net Configuration
  // ═══════════════════════════════════════════════════════════════════
  static const String bunnyLibraryId = '585285'; // Library ID for embed URLs
  static const String bunnyPullZone =
      'd3da200b-731'; // Pull Zone ID for CDN URLs (thumbnails, HLS, etc.)

  /// Get thumbnail URL for any video ID
  static String getThumbnailUrl(String videoId) {
    return 'https://vz-$bunnyPullZone.b-cdn.net/$videoId/thumbnail.jpg';
  }

  // ═══════════════════════════════════════════════════════════════════
  // GUIDED MEDITATIONS
  // ═══════════════════════════════════════════════════════════════════
  // Replace BUNNY_VIDEO_GUID_X with actual video GUIDs from Bunny.net

  static const List<MeditationVideo> guided = [
    MeditationVideo(
      id: '7853775c-1a73-4a41-bf5e-71e0d3304023', // ← Replace with your video GUID
      title: 'Morning Awakening Meditation',
      duration: '1 min',
      description: 'Start your day with intention and clarity',
    ),
    MeditationVideo(
      id: 'a83e3735-e859-4190-96cc-e5e0ddad0064', // ← Replace with your video GUID
      title: 'Grounding Body Scan',
      duration: '10 min',
      description: 'Connect deeply with your physical presence',
    ),
    MeditationVideo(
      id: 'aa9e702a-c80c-49ec-aa80-ff5f6a6fec13', // ← Replace with your video GUID
      title: 'Gratitude & Reflection',
      duration: '10 min',
      description: 'Cultivate appreciation and inner peace',
    ),
    MeditationVideo(
      id: '1fc69684-7077-43b9-b130-afa920337371', // ← Replace with your video GUID
      title: 'Anxiety Release Journey',
      duration: '2 min',
      description: 'Let go of worry and find your center',
    ),
    MeditationVideo(
      id: '4bee5137-aa48-4604-a45a-a9a02f2b43e7', // ← Replace with your video GUID
      title: 'Self-Compassion Practice',
      duration: '8 min',
      description: 'Embrace yourself with loving kindness',
    ),
  ];

  // ═══════════════════════════════════════════════════════════════════
  // NON-GUIDED MEDITATIONS
  // ═══════════════════════════════════════════════════════════════════

  static const List<MeditationVideo> nonGuided = [
    MeditationVideo(
      id: 'af19d427-41a7-4218-881d-8de69cdefac6', // ← Replace with your video GUID
      title: 'Silent Meditation - Bell Only',
      duration: '5 min',
      description: 'Pure silence with opening and closing bells',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_7', // ← Replace with your video GUID
      title: 'Breathing Space',
      duration: '15 min',
      description: 'Follow your breath without guidance',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_8', // ← Replace with your video GUID
      title: 'Extended Silence Practice',
      duration: '45 min',
      description: 'Deep contemplative sitting',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_9', // ← Replace with your video GUID
      title: 'Quick Reset - 5 Minutes',
      duration: '5 min',
      description: 'Brief pause for busy moments',
    ),
  ];

  // ═══════════════════════════════════════════════════════════════════
  // MUSIC ONLY / HEALING FREQUENCIES
  // ═══════════════════════════════════════════════════════════════════

  static const List<MeditationVideo> music = [
    MeditationVideo(
      id: 'AOi2lAm6sVxGK00902n02rugpS5ddM1G5zOJ4fhp6f02dyM',
      muxPlaybackId: 'AOi2lAm6sVxGK00902n02rugpS5ddM1G5zOJ4fhp6f02dyM',
      title: 'Alpha Binaural Beats (10 Hz)',
      duration: '30 min',
      description: 'Alpha wave entrainment for focus and deep relaxation',
    ),
    MeditationVideo(
      id: '00uNAkaVvJNhXRP00E1bycipHPIBqM00JDK7Oe1juGRNHg',
      muxPlaybackId: '00uNAkaVvJNhXRP00E1bycipHPIBqM00JDK7Oe1juGRNHg',
      title: '432 Hz Healing Frequency',
      duration: '60 min',
      description: 'Universal healing vibration for cellular repair',
    ),
    MeditationVideo(
      id: 'jENEXlBOtmZlreaBVRuBWU00dJ5fEyV6BrnDX9u01JHHU',
      muxPlaybackId: 'jENEXlBOtmZlreaBVRuBWU00dJ5fEyV6BrnDX9u01JHHU',
      title: '528 Hz Love Frequency',
      duration: '45 min',
      description: 'DNA repair and transformation tone',
    ),
    MeditationVideo(
      id: 'RrsAq3duiskb01LdxVIOFI0168jvB9HvRYqqtFtuTVUiY',
      muxPlaybackId: 'RrsAq3duiskb01LdxVIOFI0168jvB9HvRYqqtFtuTVUiY',
      title: 'Crystal Bowl Meditation (639 Hz)',
      duration: '35 min',
      description: 'Pure vibrational healing tones',
    ),
    MeditationVideo(
      id: 'qax02Pk00bz3jiy3BiAcxGodpVKqQXMXpoyWUr00aqUXzM',
      muxPlaybackId: 'qax02Pk00bz3jiy3BiAcxGodpVKqQXMXpoyWUr00aqUXzM',
      title: 'Tibetan Singing Bowls',
      duration: '40 min',
      description: 'Ancient healing sound bath experience',
    ),
    MeditationVideo(
      id: 't7brrYdtLizVCf8wT31d2GUaM00aO1LjG024VZ02SKeY1I',
      muxPlaybackId: 't7brrYdtLizVCf8wT31d2GUaM00aO1LjG024VZ02SKeY1I',
      title: '741 Hz Detox Frequency',
      duration: '50 min',
      description: 'Cleansing and purification sound therapy',
    ),
  ];

  // ═══════════════════════════════════════════════════════════════════
  // VISUAL MEDITATIONS
  // ═══════════════════════════════════════════════════════════════════

  static const List<MeditationVideo> visual = [
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_16', // ← Replace with your video GUID
      title: 'Ocean Waves & Sunset',
      duration: '20 min',
      description: 'Calming coastal meditation visuals',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_17', // ← Replace with your video GUID
      title: 'Northern Lights Flow',
      duration: '25 min',
      description: 'Ethereal aurora borealis journey',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_18', // ← Replace with your video GUID
      title: 'Sacred Geometry Animation',
      duration: '15 min',
      description: 'Hypnotic patterns and healing symbols',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_19', // ← Replace with your video GUID
      title: 'Forest Canopy Walk',
      duration: '30 min',
      description: 'Peaceful nature immersion experience',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_20', // ← Replace with your video GUID
      title: 'Mandala Meditation',
      duration: '20 min',
      description: 'Rotating sacred art with gentle music',
    ),
  ];

  // ═══════════════════════════════════════════════════════════════════
  // SLEEP FREQUENCIES (Long-form overnight sessions)
  // ═══════════════════════════════════════════════════════════════════

  static const List<MeditationVideo> sleep = [
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_21', // ← Replace with your video GUID
      title: '8 Hour Deep Sleep Frequency',
      duration: '8 hrs',
      description: 'All-night delta wave healing journey',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_22', // ← Replace with your video GUID
      title: 'Overnight Rain & Thunder',
      duration: '10 hrs',
      description: 'Natural sleep sounds for deep rest',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_23', // ← Replace with your video GUID
      title: '12 Hour 528Hz Sleep Healing',
      duration: '12 hrs',
      description: 'Extended cellular repair during rest',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_24', // ← Replace with your video GUID
      title: 'Lucid Dreaming Frequency',
      duration: '8 hrs',
      description: 'Theta waves for conscious dreaming',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_25', // ← Replace with your video GUID
      title: 'Full Moon Sleep Meditation',
      duration: '9 hrs',
      description: 'Lunar energy healing all night',
    ),
  ];

  // ═══════════════════════════════════════════════════════════════════
  // CATEGORIES CONFIGURATION
  // ═══════════════════════════════════════════════════════════════════

  static const List<MeditationCategory> categories = [
    MeditationCategory(
      id: 'guided',
      label: 'Guided Meditations',
      icon: Icons.auto_awesome,
      gradientColors: [Color(0xFF8B5CF6), Color(0xFF7C3AED)],
    ),
    MeditationCategory(
      id: 'nonGuided',
      label: 'Non-Guided',
      icon: Icons.wb_sunny,
      gradientColors: [Color(0xFFFBBF24), Color(0xFFF59E0B)],
    ),
    MeditationCategory(
      id: 'music',
      label: 'Music Only',
      icon: Icons.waves,
      gradientColors: [Color(0xFF22D3EE), Color(0xFF3B82F6)],
    ),
    MeditationCategory(
      id: 'visual',
      label: 'Visual Meditations',
      icon: Icons.auto_awesome,
      gradientColors: [Color(0xFFF472B6), Color(0xFFFB7185)],
    ),
    MeditationCategory(
      id: 'sleep',
      label: 'Sleep Frequencies',
      icon: Icons.nightlight_round,
      gradientColors: [Color(0xFF6366F1), Color(0xFF7C3AED)],
    ),
  ];

  // ═══════════════════════════════════════════════════════════════════
  // GET ALL VIDEOS BY CATEGORY
  // ═══════════════════════════════════════════════════════════════════

  static Map<String, List<MeditationVideo>> getAllVideos() {
    return {
      'guided': guided,
      'nonGuided': nonGuided,
      'music': music,
      'visual': visual,
      'sleep': sleep,
    };
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// QUICK SETUP CHECKLIST - Follow these steps in order:
// ═══════════════════════════════════════════════════════════════════════════
//
// [ ] 1. Get Bunny.net Library ID
//        → Go to: https://panel.bunny.net/stream
//        → Copy your Library ID
//        → Replace 'YOUR_LIBRARY_ID' above (line 50)
//
// [ ] 2. Get Video GUIDs for all 25 videos
//        → In Bunny.net, click each video to see its GUID
//        → Copy each GUID (looks like: abc123-def456-ghi789)
//
// [ ] 3. Replace all BUNNY_VIDEO_GUID_X placeholders
//        → Replace BUNNY_VIDEO_GUID_1 through BUNNY_VIDEO_GUID_25
//        → Update video titles/descriptions if needed
//
// [ ] 4. Enable embedding in Bunny.net
//        → Library Settings → Security
//        → Enable "Allow embedding"
//        → Set "Allowed referrers" to "*" or your domain
//
// [ ] 5. Test your setup
//        → Run: flutter run
//        → Navigate to meditation page
//        → Videos should play!
//
// ═══════════════════════════════════════════════════════════════════════════

// ═══════════════════════════════════════════════════════════════════════════
// EXAMPLE: What your video entries should look like after setup
// ═══════════════════════════════════════════════════════════════════════════
//
// BEFORE:
// MeditationVideo(
//   id: 'BUNNY_VIDEO_GUID_1',
//   title: 'Morning Awakening Meditation',
//   duration: '15 min',
//   description: 'Start your day with intention and clarity',
// ),
//
// AFTER:
// MeditationVideo(
//   id: 'abc123-def456-ghi789-jkl012',  // ← Your actual GUID from Bunny.net
//   title: 'Morning Awakening Meditation',
//   duration: '15 min',
//   description: 'Start your day with intention and clarity',
// ),
//
// ═══════════════════════════════════════════════════════════════════════════

// ═══════════════════════════════════════════════════════════════════════════
// VIDEO MAPPING TRACKER (Optional - helpful for organizing)
// ═══════════════════════════════════════════════════════════════════════════
//
// You can use this table to track which Bunny videos go where:
//
// | Placeholder        | Category   | Bunny GUID | Title                     |
// |--------------------|------------|------------|---------------------------|
// | BUNNY_VIDEO_GUID_1 | guided     | ???        | Morning Awakening         |
// | BUNNY_VIDEO_GUID_2 | guided     | ???        | Grounding Body Scan       |
// | BUNNY_VIDEO_GUID_3 | guided     | ???        | Gratitude & Reflection    |
// | BUNNY_VIDEO_GUID_4 | guided     | ???        | Anxiety Release           |
// | BUNNY_VIDEO_GUID_5 | guided     | ???        | Self-Compassion           |
// | BUNNY_VIDEO_GUID_6 | nonGuided  | ???        | Silent Meditation         |
// | BUNNY_VIDEO_GUID_7 | nonGuided  | ???        | Breathing Space           |
// | BUNNY_VIDEO_GUID_8 | nonGuided  | ???        | Extended Silence          |
// | BUNNY_VIDEO_GUID_9 | nonGuided  | ???        | Quick Reset               |
// | BUNNY_VIDEO_GUID_10| music      | ???        | 432Hz Healing             |
// | BUNNY_VIDEO_GUID_11| music      | ???        | 528Hz Love                |
// | BUNNY_VIDEO_GUID_12| music      | ???        | Binaural Beats            |
// | BUNNY_VIDEO_GUID_13| music      | ???        | Tibetan Bowls             |
// | BUNNY_VIDEO_GUID_14| music      | ???        | Crystal Bowl              |
// | BUNNY_VIDEO_GUID_15| music      | ???        | 741Hz Detox               |
// | BUNNY_VIDEO_GUID_16| visual     | ???        | Ocean Waves               |
// | BUNNY_VIDEO_GUID_17| visual     | ???        | Northern Lights           |
// | BUNNY_VIDEO_GUID_18| visual     | ???        | Sacred Geometry           |
// | BUNNY_VIDEO_GUID_19| visual     | ???        | Forest Canopy             |
// | BUNNY_VIDEO_GUID_20| visual     | ???        | Mandala                   |
// | BUNNY_VIDEO_GUID_21| sleep      | ???        | 8 Hour Deep Sleep         |
// | BUNNY_VIDEO_GUID_22| sleep      | ???        | Overnight Rain            |
// | BUNNY_VIDEO_GUID_23| sleep      | ???        | 12 Hour 528Hz             |
// | BUNNY_VIDEO_GUID_24| sleep      | ???        | Lucid Dreaming            |
// | BUNNY_VIDEO_GUID_25| sleep      | ???        | Full Moon Sleep           |
//
// ═══════════════════════════════════════════════════════════════════════════
