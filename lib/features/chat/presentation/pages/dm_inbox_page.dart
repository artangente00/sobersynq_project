import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart';
import '../../../../core/widgets/app_cached_image.dart';
import '../../../../routes/app_routes.dart';
import '../controllers/dm_inbox_controller.dart';

class DmInboxPage extends StatelessWidget {
  const DmInboxPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(DmInboxController());

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundColor,
        elevation: 0,
        title: Text(
          'Messages',
          style: AppTheme.headingMedium.copyWith(
            fontSize: UiScale.s(18),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      backgroundColor: AppTheme.backgroundColor,
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = controller.threads;
        if (items.isEmpty) {
          return Center(
            child: Text(
              'No conversations yet',
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textSecondary,
                fontSize: 14,
              ),
            ),
          );
        }

        return ListView.builder(
          itemCount: items.length,
          itemBuilder: (_, idx) {
            final item = items[idx];
            final preview = item.lastText.isEmpty ? 'Say hello' : item.lastText;
            return ListTile(
              onTap: () => Get.toNamed(
                AppRoutes.directMessage,
                arguments: {
                  'peerUid': item.peerUid,
                  'peerName': item.peerName,
                  'peerPhotoUrl': item.peerPhotoUrl,
                },
              ),
              leading: _Avatar(
                photoUrl: item.peerPhotoUrl,
                peerUid: item.peerUid,
                peerName: item.peerName,
              ),
              title: Text(
                item.peerName,
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                preview,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.caption.copyWith(color: AppTheme.textSecondary),
              ),
              trailing: Text(
                _formatTime(item.updatedAt),
                style: AppTheme.caption.copyWith(
                  color: AppTheme.textSecondary,
                  fontSize: UiScale.s(11),
                ),
              ),
            );
          },
        );
      }),
    );
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
      final two = (int v) => v.toString().padLeft(2, '0');
      return '${two(dt.hour)}:${two(dt.minute)}';
    }
    return '${dt.month}/${dt.day}/${dt.year}';
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.photoUrl,
    required this.peerUid,
    required this.peerName,
  });

  final String? photoUrl;
  final String peerUid;
  final String peerName;

  String _fallbackUrl() {
    final seed = Uri.encodeComponent(
      peerUid.trim().isNotEmpty ? peerUid.trim() : peerName.trim(),
    );
    return 'https://api.dicebear.com/9.x/adventurer-neutral/png?seed=$seed&radius=50';
  }

  @override
  Widget build(BuildContext context) {
    final url = (photoUrl ?? '').trim();
    final displayUrl = url.isNotEmpty ? url : _fallbackUrl();
    return Container(
      width: UiScale.s(40),
      height: UiScale.s(40),
      decoration: BoxDecoration(
        color: AppTheme.accentPurple.withOpacity(0.15),
        shape: BoxShape.circle,
      ),
      child: AppCircularCachedImage(
        imageUrl: displayUrl,
        size: UiScale.s(40),
        errorWidget: ClipOval(
          child: Container(
            color: AppTheme.accentPurple.withOpacity(0.15),
            child: Icon(Icons.person_outline, color: AppTheme.accentPurple),
          ),
        ),
      ),
    );
  }
}
