import 'package:flutter/material.dart';

class MeditationVideo {
  final String id;
  final String title;
  final String duration;
  final String description;

  const MeditationVideo({
    required this.id,
    required this.title,
    required this.duration,
    required this.description,
  });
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
  // Replace BUNNY_VIDEO_GUID_X with actual video IDs from Bunny.net
  static const String bunnyLibraryId =
      'YOUR_LIBRARY_ID'; // TODO: Add your Bunny.net library ID

  static const List<MeditationVideo> guided = [
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_1',
      title: 'Morning Awakening Meditation',
      duration: '15 min',
      description: 'Start your day with intention and clarity',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_2',
      title: 'Grounding Body Scan',
      duration: '20 min',
      description: 'Connect deeply with your physical presence',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_3',
      title: 'Gratitude & Reflection',
      duration: '10 min',
      description: 'Cultivate appreciation and inner peace',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_4',
      title: 'Anxiety Release Journey',
      duration: '25 min',
      description: 'Let go of worry and find your center',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_5',
      title: 'Self-Compassion Practice',
      duration: '12 min',
      description: 'Embrace yourself with loving kindness',
    ),
  ];

  static const List<MeditationVideo> nonGuided = [
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_6',
      title: 'Silent Meditation - Bell Only',
      duration: '30 min',
      description: 'Pure silence with opening and closing bells',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_7',
      title: 'Breathing Space',
      duration: '15 min',
      description: 'Follow your breath without guidance',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_8',
      title: 'Extended Silence Practice',
      duration: '45 min',
      description: 'Deep contemplative sitting',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_9',
      title: 'Quick Reset - 5 Minutes',
      duration: '5 min',
      description: 'Brief pause for busy moments',
    ),
  ];

  static const List<MeditationVideo> music = [
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_10',
      title: '432Hz Healing Frequency',
      duration: '60 min',
      description: 'Universal healing vibration for cellular repair',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_11',
      title: '528Hz Love Frequency',
      duration: '45 min',
      description: 'DNA repair and transformation tone',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_12',
      title: 'Binaural Beats - Deep Focus',
      duration: '30 min',
      description: 'Alpha waves for concentration and flow',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_13',
      title: 'Tibetan Singing Bowls',
      duration: '40 min',
      description: 'Ancient healing sound bath experience',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_14',
      title: 'Crystal Bowl Meditation',
      duration: '35 min',
      description: 'Pure vibrational healing tones',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_15',
      title: '741Hz Detox Frequency',
      duration: '50 min',
      description: 'Cleansing and purification sound therapy',
    ),
  ];

  static const List<MeditationVideo> visual = [
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_16',
      title: 'Ocean Waves & Sunset',
      duration: '20 min',
      description: 'Calming coastal meditation visuals',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_17',
      title: 'Northern Lights Flow',
      duration: '25 min',
      description: 'Ethereal aurora borealis journey',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_18',
      title: 'Sacred Geometry Animation',
      duration: '15 min',
      description: 'Hypnotic patterns and healing symbols',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_19',
      title: 'Forest Canopy Walk',
      duration: '30 min',
      description: 'Peaceful nature immersion experience',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_20',
      title: 'Mandala Meditation',
      duration: '20 min',
      description: 'Rotating sacred art with gentle music',
    ),
  ];

  static const List<MeditationVideo> sleep = [
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_21',
      title: '8 Hour Deep Sleep Frequency',
      duration: '8 hrs',
      description: 'All-night delta wave healing journey',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_22',
      title: 'Overnight Rain & Thunder',
      duration: '10 hrs',
      description: 'Natural sleep sounds for deep rest',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_23',
      title: '12 Hour 528Hz Sleep Healing',
      duration: '12 hrs',
      description: 'Extended cellular repair during rest',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_24',
      title: 'Lucid Dreaming Frequency',
      duration: '8 hrs',
      description: 'Theta waves for conscious dreaming',
    ),
    MeditationVideo(
      id: 'BUNNY_VIDEO_GUID_25',
      title: 'Full Moon Sleep Meditation',
      duration: '9 hrs',
      description: 'Lunar energy healing all night',
    ),
  ];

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
