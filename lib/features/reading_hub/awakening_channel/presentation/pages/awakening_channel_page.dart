import 'package:flutter/material.dart';

import 'package:sober_synq/core/theme/app_theme.dart';
import 'package:sober_synq/core/utils/ui_scale.dart';
import 'package:sober_synq/core/widgets/custom_background.dart';

class AwakeningChannelPage extends StatelessWidget {
  const AwakeningChannelPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              UiScale.s(20),
              UiScale.s(12),
              UiScale.s(20),
              UiScale.s(28),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded),
                  color: Colors.white,
                ),
                SizedBox(height: UiScale.s(8)),
                Text(
                  'Awakening Channel',
                  style: AppTheme.headingLarge.copyWith(
                    fontSize: UiScale.s(28),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: UiScale.s(10)),
                Text(
                  'A space for inspiration and spiritual recovery readings when you want grounding, perspective, and a calmer pace.',
                  style: AppTheme.bodyMedium.copyWith(
                    fontSize: UiScale.s(14),
                    color: Colors.white.withOpacity(0.76),
                    height: 1.5,
                  ),
                ),
                SizedBox(height: UiScale.s(24)),
                _HighlightCard(
                  icon: Icons.star_rounded,
                  title: 'Today\'s Reflection',
                  body:
                      'Recovery is often quiet before it becomes visible. Small honest choices, repeated long enough, become a different life.',
                ),
                SizedBox(height: UiScale.s(18)),
                _ReadingSection(
                  title: 'Spiritual Recovery',
                  entries: const [
                    'Pause long enough to notice what is true, not just what is loud.',
                    'Healing does not require perfection. It requires willingness and repeated return.',
                    'Let the next right action be enough for today.',
                  ],
                ),
                SizedBox(height: UiScale.s(18)),
                _ReadingSection(
                  title: 'Encouragement',
                  entries: const [
                    'You do not need a dramatic breakthrough to be changing.',
                    'Peace can begin as structure: one call, one prayer, one honest conversation.',
                    'The life you are building is shaped most by what you practice in private.',
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HighlightCard extends StatelessWidget {
  const _HighlightCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(UiScale.s(20)),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(UiScale.s(24)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF32245C), Color(0xFF12172D)],
        ),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: UiScale.s(48),
            height: UiScale.s(48),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(UiScale.s(16)),
            ),
            child: Icon(
              icon,
              color: const Color(0xFFF5C411),
              size: UiScale.s(28),
            ),
          ),
          SizedBox(height: UiScale.s(16)),
          Text(
            title,
            style: AppTheme.headingMedium.copyWith(
              fontSize: UiScale.s(20),
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: UiScale.s(10)),
          Text(
            body,
            style: AppTheme.bodyMedium.copyWith(
              fontSize: UiScale.s(14),
              color: Colors.white.withOpacity(0.78),
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadingSection extends StatelessWidget {
  const _ReadingSection({required this.title, required this.entries});

  final String title;
  final List<String> entries;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(UiScale.s(18)),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(UiScale.s(20)),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTheme.headingMedium.copyWith(
              fontSize: UiScale.s(18),
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: UiScale.s(14)),
          for (final entry in entries) ...[
            Text(
              entry,
              style: AppTheme.bodyMedium.copyWith(
                fontSize: UiScale.s(14),
                color: Colors.white.withOpacity(0.78),
                height: 1.55,
              ),
            ),
            SizedBox(height: UiScale.s(12)),
          ],
        ],
      ),
    );
  }
}
