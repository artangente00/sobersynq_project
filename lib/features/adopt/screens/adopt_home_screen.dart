// lib/features/adopt/screens/adopt_home_screen.dart

import 'package:flutter/material.dart';
import '../theme/adopt_theme.dart';
import 'readiness_quiz_screen.dart';
import 'animal_listing_screen.dart';

class AdoptHomeScreen extends StatelessWidget {
  const AdoptHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdoptTheme.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 280,
            floating: false,
            pinned: true,
            backgroundColor: AdoptTheme.navy,
            flexibleSpace: FlexibleSpaceBar(
              title: const Text(
                'Adopt a Friend',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AdoptTheme.navy, AdoptTheme.teal],
                      ),
                    ),
                  ),
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 20),
                        SizedBox(
                          width: 132,
                          height: 90,
                          child: Stack(
                            children: const [
                              Positioned(
                                left: 14,
                                top: 0,
                                child: Icon(
                                  Icons.pets,
                                  size: 56,
                                  color: AdoptTheme.gold,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black,
                                      blurRadius: 0,
                                      offset: Offset(2, 2),
                                    ),
                                  ],
                                ),
                              ),
                              Positioned(
                                left: 56,
                                top: 34,
                                child: Icon(
                                  Icons.pets,
                                  size: 56,
                                  color: AdoptTheme.gold,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black,
                                      blurRadius: 0,
                                      offset: Offset(2, 2),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Meet Your New Best Friend',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const Text(
                          'Palm Springs Animal Shelter',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionCard(
                    emoji: '❓',
                    title: 'Are You Ready to be a Fur-Paw Parent?',
                    subtitle:
                        'Take our 5-question quiz to see if you\'re ready to give a pet their forever home.',
                    buttonText: 'Take the Quiz',
                    buttonColor: AdoptTheme.teal,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ReadinessQuizScreen(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _SectionCard(
                    emoji: '🐶',
                    title: 'Meet the Animals',
                    subtitle:
                        'Browse dogs and cats currently available for adoption at Palm Springs Animal Shelter.',
                    buttonText: 'Browse Now',
                    buttonColor: AdoptTheme.gold,
                    isDark: false,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AnimalListingScreen(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const _StatsRow(),
                  const SizedBox(height: 24),
                  const _AboutSection(),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String emoji;
  final String title;
  final String subtitle;
  final String buttonText;
  final Color buttonColor;
  final bool isDark;
  final VoidCallback onTap;

  const _SectionCard({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.buttonText,
    required this.buttonColor,
    this.isDark = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AdoptTheme.navy : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 40)),
          const SizedBox(height: 12),
          Text(
            title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : AdoptTheme.navy,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.white70 : AdoptTheme.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: buttonColor,
                foregroundColor: buttonColor == AdoptTheme.gold
                    ? AdoptTheme.navy
                    : Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: Text(
                buttonText,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StatChip(label: 'Dogs', value: '50+', emoji: '🐕'),
        const SizedBox(width: 12),
        _StatChip(label: 'Cats', value: '30+', emoji: '🐈'),
        const SizedBox(width: 12),
        _StatChip(label: 'Adoptions\nThis Month', value: '40+', emoji: '🏠'),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final String emoji;

  const _StatChip({
    required this.label,
    required this.value,
    required this.emoji,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AdoptTheme.teal,
              ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                color: AdoptTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AboutSection extends StatelessWidget {
  const _AboutSection();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AdoptTheme.teal.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdoptTheme.teal.withOpacity(0.2)),
      ),
      child: const Row(
        children: [
          Text('🏡', style: TextStyle(fontSize: 32)),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Palm Springs Animal Shelter',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: AdoptTheme.navy,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Dedicated to finding forever homes for animals in the Coachella Valley.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AdoptTheme.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
