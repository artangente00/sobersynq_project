import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:sober_synq/core/theme/app_theme.dart';
import 'package:sober_synq/core/utils/ui_scale.dart';
import 'package:sober_synq/core/widgets/custom_background.dart';
import 'package:sober_synq/features/reading_hub/awakening_channel/presentation/pages/awakening_channel_page.dart';
import 'package:sober_synq/features/reading_hub/blog/presentation/pages/recovery_blog_page.dart';

class ReadingHubPage extends StatelessWidget {
  const ReadingHubPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              UiScale.s(20),
              UiScale.s(24),
              UiScale.s(20),
              UiScale.s(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reading Hub',
                  style: AppTheme.headingLarge.copyWith(
                    fontSize: UiScale.s(30),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: UiScale.s(10)),
                Text(
                  'Browse recovery articles, educational guides, and spiritual readings curated to support your next step.',
                  style: AppTheme.bodyMedium.copyWith(
                    fontSize: UiScale.s(14),
                    color: Colors.white.withOpacity(0.75),
                    height: 1.5,
                  ),
                ),
                SizedBox(height: UiScale.s(28)),
                _ReadingCard(
                  icon: Icons.article_outlined,
                  title: 'Blog',
                  description:
                      'Recovery articles, guides, and educational content',
                  buttonLabel: 'View Blog',
                  onTap: () => Get.to(() => const RecoveryBlogPage()),
                ),
                SizedBox(height: UiScale.s(16)),
                _ReadingCard(
                  icon: Icons.star_rounded,
                  title: 'Awakening Channel',
                  description: 'Inspiration and spiritual recovery readings',
                  buttonLabel: 'View Channel',
                  onTap: () => Get.to(() => const AwakeningChannelPage()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReadingCard extends StatelessWidget {
  const _ReadingCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.buttonLabel,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final String buttonLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(UiScale.s(22)),
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(minHeight: UiScale.s(260)),
        padding: EdgeInsets.all(UiScale.s(18)),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(UiScale.s(22)),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF18233F), Color(0xFF0B1024)],
          ),
          border: Border.all(
            color: Colors.white.withOpacity(0.12),
            width: UiScale.s(1.2),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.18),
              blurRadius: UiScale.s(20),
              offset: Offset(0, UiScale.s(10)),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: UiScale.s(52),
              height: UiScale.s(52),
              decoration: BoxDecoration(
                color: const Color(0xFF1F8CFF).withOpacity(0.14),
                borderRadius: BorderRadius.circular(UiScale.s(16)),
              ),
              child: Icon(
                icon,
                color: const Color(0xFF82C4FF),
                size: UiScale.s(28),
              ),
            ),
            SizedBox(height: UiScale.s(18)),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTheme.headingMedium.copyWith(
                fontSize: UiScale.s(20),
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: UiScale.s(10)),
            Text(
              description,
              textAlign: TextAlign.center,
              style: AppTheme.bodyMedium.copyWith(
                fontSize: UiScale.s(13),
                color: Colors.white.withOpacity(0.72),
                height: 1.45,
              ),
            ),
            SizedBox(height: UiScale.s(18)),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onTap,
                style: AppTheme.primaryButtonStyle.copyWith(
                  minimumSize: WidgetStatePropertyAll(
                    Size(double.infinity, UiScale.s(48)),
                  ),
                  padding: WidgetStatePropertyAll(
                    EdgeInsets.symmetric(vertical: UiScale.s(12)),
                  ),
                  shape: WidgetStatePropertyAll(
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(UiScale.s(14)),
                    ),
                  ),
                ),
                child: Text(
                  buttonLabel,
                  style: TextStyle(
                    fontSize: UiScale.s(13),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
