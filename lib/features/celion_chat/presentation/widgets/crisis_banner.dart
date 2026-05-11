// lib/features/celion_chat/presentation/widgets/crisis_banner.dart

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/models/celion_models.dart';

class CrisisBanner extends StatelessWidget {
  final CrisisLevel level;

  const CrisisBanner({super.key, required this.level});

  bool get _visible =>
      level == CrisisLevel.suicidal || level == CrisisLevel.relapse;

  Color get _bgColor => level == CrisisLevel.suicidal
      ? const Color(0xFF7F1D1D)
      : const Color(0xFF78350F);

  String get _title => level == CrisisLevel.suicidal
      ? 'You are not alone — help is here'
      : 'Crisis support is available';

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.favorite, color: Colors.white, size: 16),
              const SizedBox(width: 6),
              Text(
                _title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _ResourceButton(
                label: 'Call/Text 988',
                uri: Uri.parse('tel:988'),
              ),
              const SizedBox(width: 8),
              _ResourceButton(
                label: 'SAMHSA Helpline',
                uri: Uri.parse('tel:18006624357'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ResourceButton extends StatelessWidget {
  final String label;
  final Uri uri;

  const _ResourceButton({required this.label, required this.uri});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => launchUrl(uri),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withOpacity(0.3)),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
