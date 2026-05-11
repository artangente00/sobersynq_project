import 'package:flutter/material.dart';

import '../../../../core/screens/dating_intro_screen.dart';

class SoberMatchPage extends StatefulWidget {
  const SoberMatchPage({super.key});

  @override
  State<SoberMatchPage> createState() => _SoberMatchPageState();
}

class _SoberMatchPageState extends State<SoberMatchPage>
    with SingleTickerProviderStateMixin {
  static const Color _pink = Color(0xFFF472B6);
  static const Color _hotPink = Color(0xFFEC4899);
  static const Color _inactiveTab = Color(0xFFE0E0E0);
  static const Color _pageBackground = Color(0xFFFFF7FB);
  static const Color _cardBackground = Colors.white;

  static const List<String> _tabs = [
    'Profiles',
    'Matches',
    'Prompts',
    'Messages',
  ];

  static const Map<String, List<_DatingCardData>> _tabContent = {
    'Profiles': [
      _DatingCardData(
        title: 'Mia, 29',
        subtitle: 'Austin, TX',
        body:
            'Morning meetings, long walks, and honest conversations. Building something grounded and gentle.',
      ),
      _DatingCardData(
        title: 'Jordan, 34',
        subtitle: 'Nashville, TN',
        body:
            'Sober musician who likes early dinners, river trails, and people who can laugh at hard things.',
      ),
      _DatingCardData(
        title: 'Elena, 31',
        subtitle: 'San Diego, CA',
        body:
            'I value peace, recovery community, and people who communicate clearly. Beach sunrise is my reset button.',
      ),
    ],
    'Matches': [
      _DatingCardData(
        title: 'Soul Match Queue',
        subtitle: 'High alignment',
        body: '3 new high-compatibility connections this week.',
      ),
      _DatingCardData(
        title: 'Warm Intros',
        subtitle: 'Shared recovery rhythm',
        body: 'Profiles with aligned recovery goals and dating pace.',
      ),
      _DatingCardData(
        title: 'Nearby Energy',
        subtitle: 'Local and sober-first',
        body: 'People in your region who prefer calm, substance-free dates.',
      ),
    ],
    'Prompts': [
      _DatingCardData(
        title: 'My calmest version of love looks like...',
        subtitle: 'Prompt',
        body:
            'Consistency, honesty, and someone who respects the work recovery takes.',
      ),
      _DatingCardData(
        title: 'An ideal sober weekend for me is...',
        subtitle: 'Prompt',
        body:
            'Morning coffee, a meeting, one outdoor plan, and dinner with no chaos attached.',
      ),
      _DatingCardData(
        title: 'One thing I am actively healing is...',
        subtitle: 'Prompt',
        body:
            'Learning to stop chasing intensity and choose steadiness instead.',
      ),
    ],
    'Messages': [
      _DatingCardData(
        title: 'Mia',
        subtitle: 'New message',
        body: 'I liked your answer about peace over chemistry.',
      ),
      _DatingCardData(
        title: 'Jordan',
        subtitle: 'New message',
        body: 'Would you be open to a coffee date after Saturday meeting?',
      ),
      _DatingCardData(
        title: 'Elena',
        subtitle: 'New message',
        body: 'Your profile feels grounded. What keeps you centered lately?',
      ),
    ],
  };

  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this)
      ..addListener(() {
        if (mounted) {
          setState(() {});
        }
      });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageBackground,
      body: SafeArea(
        bottom: false,
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              SliverPersistentHeader(
                pinned: true,
                delegate: _FixedHeaderDelegate(
                  height: 126,
                  child: _buildHeader(),
                ),
              ),
              SliverPersistentHeader(
                pinned: true,
                delegate: _FixedHeaderDelegate(
                  height: 68,
                  child: _buildTabs(),
                ),
              ),
            ];
          },
          body: TabBarView(
            controller: _tabController,
            children: _tabs
                .map((tab) => _buildTabContent(tab, _tabContent[tab]!))
                .toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEC4899), Color(0xFFF472B6)],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            '💕 SOBERSYNQ DATING',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: const Color.fromRGBO(255, 255, 255, 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Sober Dating Mode',
              style: TextStyle(
                color: Colors.white,
                fontSize: 13.6,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: List.generate(
          _tabs.length,
          (index) {
            final isActive = _tabController.index == index;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _tabController.animateTo(index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: isActive
                          ? const Color.fromRGBO(244, 114, 182, 0.1)
                          : Colors.transparent,
                      border: Border(
                        bottom: BorderSide(
                          color: isActive ? _pink : Colors.transparent,
                          width: 3,
                        ),
                      ),
                    ),
                    child: Text(
                      _tabs[index],
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isActive ? _pink : _inactiveTab,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTabContent(String tab, List<_DatingCardData> items) {
    return ListView(
      key: PageStorageKey<String>('dating-tab-$tab'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        ...items.map(_buildContentCard),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _openDatingPage,
            style: ElevatedButton.styleFrom(
              backgroundColor: _hotPink,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
            child: const Text(
              'Join Dating Waitlist',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContentCard(_DatingCardData item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _cardBackground,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(17, 24, 39, 0.08),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.title,
            style: const TextStyle(
              color: Color(0xFF1F2937),
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            item.subtitle,
            style: const TextStyle(
              color: Color(0xFFEC4899),
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            item.body,
            style: const TextStyle(
              color: Color(0xFF4B5563),
              fontSize: 14,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  void _openDatingPage() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const DatingIntroScreen()),
    );
  }
}

class _DatingCardData {
  const _DatingCardData({
    required this.title,
    required this.subtitle,
    required this.body,
  });

  final String title;
  final String subtitle;
  final String body;
}

class _FixedHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _FixedHeaderDelegate({required this.height, required this.child});

  final double height;
  final Widget child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return child;
  }

  @override
  bool shouldRebuild(covariant _FixedHeaderDelegate oldDelegate) {
    return oldDelegate.height != height || oldDelegate.child != child;
  }
}
