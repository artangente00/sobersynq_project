// lib/features/adopt/screens/animal_detail_screen.dart

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/animal.dart';
import '../theme/adopt_theme.dart';

class AnimalDetailScreen extends StatefulWidget {
  final Animal animal;

  const AnimalDetailScreen({super.key, required this.animal});

  @override
  State<AnimalDetailScreen> createState() => _AnimalDetailScreenState();
}

class _AnimalDetailScreenState extends State<AnimalDetailScreen> {
  static const String _adoptUrl = 'https://psanimalshelter.org/adopt/';
  int _photoIndex = 0;

  @override
  Widget build(BuildContext context) {
    final animal = widget.animal;
    final photos = animal.photos.isNotEmpty
        ? animal.photos
        : ['https://placedog.net/800/600'];

    return Scaffold(
      backgroundColor: AdoptTheme.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 320,
            pinned: true,
            backgroundColor: AdoptTheme.navy,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
                    imageUrl: photos[_photoIndex],
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      color: AdoptTheme.teal.withOpacity(0.2),
                      child: const Center(
                        child: Text('🐾', style: TextStyle(fontSize: 64)),
                      ),
                    ),
                  ),
                  // Gradient overlay
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black54],
                        stops: [0.5, 1.0],
                      ),
                    ),
                  ),
                  // Photo thumbnails
                  if (photos.length > 1)
                    Positioned(
                      bottom: 16,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: photos.asMap().entries.map((e) {
                          return GestureDetector(
                            onTap: () => setState(() => _photoIndex = e.key),
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: e.key == _photoIndex ? 20 : 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: e.key == _photoIndex
                                    ? Colors.white
                                    : Colors.white54,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          );
                        }).toList(),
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
                  // Name + ID
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          animal.name,
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                            color: AdoptTheme.navy,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AdoptTheme.teal.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'ID: ${animal.id}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AdoptTheme.teal,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    animal.breed,
                    style: const TextStyle(
                      fontSize: 16,
                      color: AdoptTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Quick stats row
                  _StatsGrid(animal: animal),
                  const SizedBox(height: 24),
                  // Description
                  const Text(
                    'About Me',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AdoptTheme.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    animal.description,
                    style: const TextStyle(
                      fontSize: 15,
                      color: AdoptTheme.textPrimary,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Attributes
                  if (animal.attributes.isNotEmpty) ...[
                    const Text(
                      'Attributes',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AdoptTheme.navy,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: animal.attributes
                          .map((a) => _AttributeChip(label: a))
                          .toList(),
                    ),
                    const SizedBox(height: 24),
                  ],
                  // Health status
                  _HealthGrid(animal: animal),
                  const SizedBox(height: 32),
                  // CTA Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => _launchUrl(_adoptUrl),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AdoptTheme.teal,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        '🐾  Start the Adoption Process',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => _launchUrl(_adoptUrl),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AdoptTheme.navy),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Visit Palm Springs Animal Shelter',
                        style: TextStyle(
                          color: AdoptTheme.navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

class _StatsGrid extends StatelessWidget {
  final Animal animal;

  const _StatsGrid({required this.animal});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StatBox(label: 'Sex', value: animal.sex, emoji: '⚧'),
        const SizedBox(width: 10),
        _StatBox(label: 'Age', value: animal.displayAge, emoji: '🎂'),
        const SizedBox(width: 10),
        _StatBox(label: 'Size', value: animal.size, emoji: '📏'),
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final String emoji;

  const _StatBox({
    required this.label,
    required this.value,
    required this.emoji,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(height: 4),
            Text(
              value,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AdoptTheme.navy,
              ),
            ),
            Text(
              label,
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

class _AttributeChip extends StatelessWidget {
  final String label;

  const _AttributeChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AdoptTheme.navy.withOpacity(0.07),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 13,
          color: AdoptTheme.navy,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _HealthGrid extends StatelessWidget {
  final Animal animal;

  const _HealthGrid({required this.animal});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Health & Care',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AdoptTheme.navy,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _HealthBadge(
              label: 'Spayed/Neutered',
              active: animal.spayedNeutered,
            ),
            _HealthBadge(label: 'House Trained', active: animal.houseTrained),
            _HealthBadge(label: 'Shots Current', active: animal.shotsCurrent),
            _HealthBadge(label: 'Special Needs', active: animal.specialNeeds),
          ],
        ),
      ],
    );
  }
}

class _HealthBadge extends StatelessWidget {
  final String label;
  final bool active;

  const _HealthBadge({required this.label, required this.active});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: active ? AdoptTheme.teal.withOpacity(0.1) : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: active ? AdoptTheme.teal : Colors.grey.shade300,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            active ? Icons.check_circle : Icons.cancel,
            size: 14,
            color: active ? AdoptTheme.teal : Colors.grey.shade400,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: active ? AdoptTheme.teal : Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }
}
