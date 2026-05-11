import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:sober_synq/core/widgets/glass_ring.dart';
import '../theme/app_theme.dart';
import 'custom_card.dart';

class QuickAccessGrid extends StatelessWidget {
  final List<QuickAccessItem> items;

  const QuickAccessGrid({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 0,
        childAspectRatio: 0.95,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return _QuickAccessItem(item: item);
      },
    );
  }
}

class QuickAccessItem {
  final String title;
  final String subtitle;
  final String icon; // asset path (.svg or .png/.jpg)
  final VoidCallback? onTap;
  final Color? iconColor;

  QuickAccessItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.onTap,
    this.iconColor,
  });
}

class _QuickAccessItem extends StatelessWidget {
  final QuickAccessItem item;

  const _QuickAccessItem({required this.item});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: item.onTap,
      child: CustomCard(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GlassRing(
              size: 50,
              stroke: 0.8,
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: _buildIcon(),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              item.title,
              style: AppTheme.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: AppTheme.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              item.subtitle,
              style: AppTheme.caption.copyWith(
                fontSize: 11,
                color: AppTheme.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIcon() {
    if (item.icon.toLowerCase().endsWith('.svg')) {
      return SvgPicture.asset(
        item.icon,
        width: 30,
        height: 30,
        color: Colors.white,
      );
    } else {
      return Image.asset(item.icon, width: 30, height: 30, fit: BoxFit.cover);
    }
  }
}
