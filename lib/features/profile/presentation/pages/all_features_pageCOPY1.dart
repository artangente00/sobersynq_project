// lib/features/all_features/presentation/pages/all_features_page.dart

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:sober_synq/core/theme/app_theme.dart';
import 'package:sober_synq/core/widgets/custom_background.dart';
import 'package:sober_synq/routes/app_routes.dart';
import 'package:sober_synq/screens/home_screen.dart';
import 'package:sober_synq/features/reading_hub/presentation/pages/reading_hub_page.dart';
import 'package:sober_synq/core/widgets/coming_soon_modal.dart';
import 'package:sober_synq/core/utils/ui_scale.dart';
import '../../../dating_hub/dating_hub_entry_page.dart';

// Feature model
class _FeatureItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String category;

  _FeatureItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.category,
  });

  bool matches(String query) {
    final q = query.toLowerCase();
    return title.toLowerCase().contains(q) ||
        subtitle.toLowerCase().contains(q) ||
        category.toLowerCase().contains(q);
  }
}

class AllFeaturesPage extends StatefulWidget {
  const AllFeaturesPage({super.key});

  @override
  State<AllFeaturesPage> createState() => _AllFeaturesPageState();
}

class _AllFeaturesPageState extends State<AllFeaturesPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// ✅ Back: ALWAYS go to Profile (no pop, no loops)
  /// ✅ Back: Go to previous page
  Future<void> _handleBack(BuildContext context) async {
    // Safe snackbar close (avoid GetX snackbar crash)
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    // Close dialogs/bottom sheets safely if any are open
    if (Get.isDialogOpen == true || Get.isBottomSheetOpen == true) {
      try {
        Navigator.of(context, rootNavigator: true).pop();
      } catch (_) {}
    }

    // Go back to previous page
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Get.back();
    }
  }

  List<_FeatureItem> _getAllFeatures() {
    return [
      _FeatureItem(
        icon: Icons.trending_up,
        title: 'Sobriety Countdown',
        subtitle: 'Track your journey with milestones',
        onTap: () => Get.toNamed(AppRoutes.countdown),
        category: 'Core Features',
      ),
      _FeatureItem(
        icon: Icons.self_improvement,
        title: 'Daily Meditations',
        subtitle: 'Center your thoughts with guided practices',
        onTap: () => Get.toNamed(AppRoutes.dailyMeditation),
        category: 'Core Features',
      ),
      _FeatureItem(
        icon: Icons.favorite,
        title: 'Daily Gratitude Upload',
        subtitle: 'Share what you\'re grateful for',
        onTap: () => Get.toNamed(AppRoutes.gratitude),
        category: 'Core Features',
      ),
      _FeatureItem(
        icon: Icons.school,
        title: 'Scholarship Credits',
        subtitle: 'Earn credits through sponsor videos and quizzes',
        onTap: () => Get.toNamed(AppRoutes.scholarshipHome),
        category: 'Core Features',
      ),
      _FeatureItem(
        icon: Icons.music_note,
        title: 'Frequency Healing Library',
        subtitle: 'Explore healing frequencies',
        onTap: () => Get.toNamed(AppRoutes.frequency),
        category: 'Core Features',
      ),
      _FeatureItem(
        icon: Icons.signal_cellular_alt,
        title: 'Sober Signal',
        subtitle: 'Connect with support instantly',
        onTap: () => Get.toNamed(AppRoutes.soberSignal),
        category: 'Community',
      ),
      _FeatureItem(
        icon: Icons.people,
        title: 'Sober Match',
        subtitle: 'Find your accountability partner',
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const DatingHubEntryPage()),
          );
        },
        category: 'Community',
      ),
      _FeatureItem(
        icon: Icons.videocam,
        title: 'Raw Recovery',
        subtitle: 'Authentic stories from the community',
        onTap: () => AnimatedComingSoonModal.show(context),
        category: 'Community',
      ),
      _FeatureItem(
        icon: Icons.event,
        title: 'Events Portal',
        subtitle: 'Discover sober events near you',
        onTap: () => Get.toNamed(AppRoutes.eventsPortal),
        category: 'Community',
      ),
      _FeatureItem(
        icon: Icons.celebration,
        title: 'Party Event Planner',
        subtitle: 'Create events, RSVP, chat, and share photos',
        onTap: () {
          final user = FirebaseAuth.instance.currentUser;
          final fallbackName = user?.email?.split('@').first;
          Get.to(
            () => HomeScreen(
              userId: user?.uid ?? 'guest_user',
              userName: user?.displayName ?? fallbackName ?? 'Guest',
            ),
          );
        },
        category: 'Community',
      ),
      _FeatureItem(
        icon: Icons.star,
        title: 'Milestone Vault',
        subtitle: 'Celebrate your achievements',
        onTap: () => Get.toNamed(AppRoutes.milestoneVault),
        category: 'Growth Tools',
      ),
      _FeatureItem(
        icon: Icons.family_restroom,
        title: 'Recovery Lineage',
        subtitle: 'Map your sponsor family tree',
        onTap: () => Get.toNamed(AppRoutes.recoveryLineage),
        category: 'Growth Tools',
      ),
      _FeatureItem(
        icon: Icons.auto_awesome,
        title: '12-Step Alchemy',
        subtitle: 'Transform through the steps',
        onTap: () => Get.toNamed(AppRoutes.twelveStepAlchemy),
        category: 'Growth Tools',
      ),
      _FeatureItem(
        icon: Icons.task_alt,
        title: 'Daily Challenges & Micro-Habits',
        subtitle: 'Build lasting positive change',
        onTap: () => Get.toNamed(AppRoutes.dailyChallenges),
        category: 'Growth Tools',
      ),
      _FeatureItem(
        icon: Icons.shield_outlined,
        title: 'SafeGuard Mode',
        subtitle: 'Protection, controls, and safety tools',
        onTap: () => Get.toNamed(AppRoutes.safeguard),
        category: 'Support & Safety',
      ),
      _FeatureItem(
        icon: Icons.warning_amber_rounded,
        title: 'Distress Signal Override 2.0',
        subtitle: 'Emergency support when you need it',
        onTap: () => Get.toNamed(AppRoutes.emergency),
        category: 'Support & Safety',
      ),
      _FeatureItem(
        icon: Icons.notifications_active,
        title: 'Early Warning System (EWS)',
        subtitle: 'AI-powered relapse prevention',
        onTap: () => AnimatedComingSoonModal.show(context),
        category: 'Support & Safety',
      ),
      _FeatureItem(
        icon: Icons.verified,
        title: 'Electric Court Cards',
        subtitle: 'Verified recovery pass & tracking',
        onTap: () => AnimatedComingSoonModal.show(context),
        category: 'Support & Safety',
      ),
      _FeatureItem(
        icon: Icons.work_outline,
        title: 'Sober Work & Service Exchange',
        subtitle: 'Connect through service',
        onTap: () => Get.toNamed(AppRoutes.workExchange),
        category: 'Additional Features',
      ),
      _FeatureItem(
        icon: Icons.pets,
        title: 'Adopt a Friend',
        subtitle: 'Browse adoptable pets and take the readiness quiz',
        onTap: () => Get.toNamed(AppRoutes.adopt),
        category: 'Additional Features',
      ),
      _FeatureItem(
        icon: Icons.auto_fix_high,
        title: 'Soul Guidance Oracle (Celion)',
        subtitle: 'AI spiritual guidance',
        onTap: () => Get.toNamed(AppRoutes.oracle),
        category: 'Additional Features',
      ),
      _FeatureItem(
        icon: Icons.assignment_turned_in_outlined,
        title: 'Sponsor Assessment',
        subtitle: 'Evaluate sponsor fit and support',
        onTap: () => Get.toNamed(AppRoutes.sponsorAssessment),
        category: 'Additional Features',
      ),
      _FeatureItem(
        icon: Icons.menu_book_outlined,
        title: 'Reading Hub',
        subtitle: 'Articles, guides, and spiritual readings for recovery',
        onTap: () => Get.to(() => const ReadingHubPage()),
        category: 'Additional Features',
      ),

      _FeatureItem(
        icon: Icons.numbers,
        title: 'Angel Number',
        subtitle: 'Decode synchronicities for your recovery',
        onTap: () => Get.toNamed(AppRoutes.angelNumber),
        category: 'Additional Features',
      ),

      _FeatureItem(
        icon: Icons.shopping_bag,
        title: 'SOBERSYNQ Marketplace',
        subtitle: 'Recovery tools & resources',
        onTap: () => AnimatedComingSoonModal.show(context),
        category: 'Additional Features',
      ),
      _FeatureItem(
        icon: Icons.store,
        title: 'Community Marketplace',
        subtitle: 'Buy & sell within the community',
        onTap: () => AnimatedComingSoonModal.show(context),
        category: 'Additional Features',
      ),
      _FeatureItem(
        icon: Icons.podcasts,
        title: 'Podcast Hub',
        subtitle: 'Recovery podcasts & talks',
        onTap: () => AnimatedComingSoonModal.show(context),
        category: 'Additional Features',
      ),
    ];
  }

  List<_FeatureItem> _getFilteredFeatures() {
    final allFeatures = _getAllFeatures();
    if (_searchQuery.isEmpty) return allFeatures;
    return allFeatures.where((f) => f.matches(_searchQuery)).toList();
  }

  Map<String, List<_FeatureItem>> _groupFeaturesByCategory() {
    final filtered = _getFilteredFeatures();
    final Map<String, List<_FeatureItem>> grouped = {};
    for (final feature in filtered) {
      grouped.putIfAbsent(feature.category, () => []);
      grouped[feature.category]!.add(feature);
    }
    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final groupedFeatures = _groupFeaturesByCategory();

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;
        await _handleBack(context);
      },
      child: Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        body: CustomBackground(
          child: SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                _buildSearchBar(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(horizontal: UiScale.s(20)),
                    child: Column(
                      children: [
                        SizedBox(height: UiScale.s(12)),
                        if (_searchQuery.isEmpty)
                          ..._buildCategorizedFeatures(groupedFeatures)
                        else if (groupedFeatures.isEmpty)
                          _buildNoResults()
                        else
                          ..._buildSearchResults(groupedFeatures),
                        SizedBox(height: UiScale.s(30)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: UiScale.s(20),
        vertical: UiScale.s(16),
      ),
      child: Row(
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _handleBack(context),
            child: Container(
              width: UiScale.s(40),
              height: UiScale.s(40),
              alignment: Alignment.center,
              child: Icon(
                Icons.arrow_back_ios_new,
                color: Colors.white,
                size: UiScale.s(20),
              ),
            ),
          ),
          const Spacer(),
          Column(
            children: [
              Text(
                'All Features',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: UiScale.s(18),
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: UiScale.s(2)),
              Text(
                'Discover tools built for transformation',
                style: AppTheme.caption.copyWith(
                  fontSize: UiScale.s(11),
                  color: Colors.white.withOpacity(0.6),
                ),
              ),
            ],
          ),
          const Spacer(),
          SizedBox(width: UiScale.s(40)),
        ],
      ),
    );
  }

  // ---- rest of your code unchanged ----
  Widget _buildSearchBar() {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: UiScale.s(20),
        vertical: UiScale.s(8),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(UiScale.s(12)),
          border: Border.all(
            color: Colors.white.withOpacity(0.2),
            width: UiScale.s(1),
          ),
        ),
        child: TextField(
          controller: _searchController,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Search features...',
            hintStyle: TextStyle(
              color: Colors.white.withOpacity(0.5),
              fontSize: UiScale.s(14),
            ),
            prefixIcon: Icon(
              Icons.search,
              color: Colors.white.withOpacity(0.5),
              size: UiScale.s(20),
            ),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: Icon(
                      Icons.clear,
                      color: Colors.white.withOpacity(0.5),
                      size: UiScale.s(20),
                    ),
                    onPressed: () {
                      setState(() {
                        _searchController.clear();
                        _searchQuery = '';
                      });
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(
              horizontal: UiScale.s(16),
              vertical: UiScale.s(12),
            ),
          ),
          onChanged: (value) => setState(() => _searchQuery = value),
        ),
      ),
    );
  }

  List<Widget> _buildCategorizedFeatures(
    Map<String, List<_FeatureItem>> grouped,
  ) {
    final categories = [
      'Core Features',
      'Community',
      'Growth Tools',
      'Support & Safety',
      'Additional Features',
    ];

    final widgets = <Widget>[];

    for (final category in categories) {
      if (!grouped.containsKey(category)) continue;

      widgets.add(_buildSectionTitle(category));
      widgets.add(SizedBox(height: UiScale.s(12)));

      for (final feature in grouped[category]!) {
        widgets.add(
          _buildFeatureCard(
            icon: feature.icon,
            title: feature.title,
            subtitle: feature.subtitle,
            onTap: feature.onTap,
          ),
        );
        widgets.add(SizedBox(height: UiScale.s(12)));
      }

      widgets.add(SizedBox(height: UiScale.s(12)));
    }

    return widgets;
  }

  List<Widget> _buildSearchResults(Map<String, List<_FeatureItem>> grouped) {
    final widgets = <Widget>[];

    grouped.forEach((category, features) {
      widgets.add(_buildSectionTitle(category));
      widgets.add(SizedBox(height: UiScale.s(12)));

      for (final feature in features) {
        widgets.add(
          _buildFeatureCard(
            icon: feature.icon,
            title: feature.title,
            subtitle: feature.subtitle,
            onTap: feature.onTap,
          ),
        );
        widgets.add(SizedBox(height: UiScale.s(12)));
      }

      widgets.add(SizedBox(height: UiScale.s(12)));
    });

    return widgets;
  }

  Widget _buildNoResults() {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: UiScale.s(60)),
      child: Column(
        children: [
          Icon(
            Icons.search_off,
            size: UiScale.s(64),
            color: Colors.white.withOpacity(0.3),
          ),
          SizedBox(height: UiScale.s(16)),
          Text(
            'No features found',
            style: TextStyle(
              fontSize: UiScale.s(18),
              fontWeight: FontWeight.bold,
              color: Colors.white.withOpacity(0.7),
            ),
          ),
          SizedBox(height: UiScale.s(8)),
          Text(
            'Try searching with different keywords',
            style: TextStyle(
              fontSize: UiScale.s(14),
              color: Colors.white.withOpacity(0.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        title,
        style: TextStyle(
          fontSize: UiScale.s(16),
          fontWeight: FontWeight.bold,
          color: Colors.white,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildFeatureCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(UiScale.s(16)),
      child: Container(
        padding: EdgeInsets.all(UiScale.s(20)),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(UiScale.s(16)),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2A3A6B), Color(0xFF111827)],
          ),
          border: Border.all(
            color: const Color(0xFF2D4A7C),
            width: UiScale.s(1.5),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: UiScale.s(40),
              height: UiScale.s(40),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(UiScale.s(10)),
              ),
              child: Icon(icon, color: Colors.white, size: UiScale.s(20)),
            ),
            SizedBox(width: UiScale.s(16)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: UiScale.s(15),
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: UiScale.s(2)),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: UiScale.s(12),
                      color: Colors.white.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: Colors.white.withOpacity(0.3),
              size: UiScale.s(16),
            ),
          ],
        ),
      ),
    );
  }
}
