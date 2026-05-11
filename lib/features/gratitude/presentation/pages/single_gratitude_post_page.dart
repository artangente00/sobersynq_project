import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart';
import '../controllers/gratitude_controller.dart';
import '../widgets/gratitude_post_widget.dart';

class SingleGratitudePostPage extends StatelessWidget {
  const SingleGratitudePostPage({
    super.key,
    required this.postId,
    this.onClose,
  });

  final String postId;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(
      GratitudeController(enableFeedStream: false),
      tag: 'single_post_$postId',
    );

    controller.loadSinglePost(postId);

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () {
            Get.back();
            Future.microtask(() => onClose?.call());
          },
        ),
        title: const Text('Post'),
      ),
      body: Obx(() {
        if (controller.recentPosts.isEmpty) {
          return Center(
            child: Text(
              'Post not available.',
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
          );
        }

        final post = controller.recentPosts.first;

        return SingleChildScrollView(
          padding: EdgeInsets.all(UiScale.s(16)),
          child: GratitudePostWidget(
            key: controller.keyForPost(post.id),
            post: post,
            controller: controller,
          ),
        );
      }),
    );
  }
}
