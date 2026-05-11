import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sober_synq/core/services/firebase_auth_service.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart';
import '../../../../core/widgets/app_cached_image.dart';
import '../../../../core/widgets/custom_background.dart';
import '../../../../routes/app_routes.dart';
import '../controllers/public_profile_controller.dart';
import '../../../gratitude/presentation/widgets/gratitude_post_widget.dart';

class PublicProfilePage extends StatelessWidget {
  const PublicProfilePage({super.key, this.userIdOverride});

  /// When provided, use this uid instead of relying on Get.arguments.
  final String? userIdOverride;

  @override
  Widget build(BuildContext context) {
    final args = Get.arguments as Map<String, dynamic>? ?? {};
    final argUid = args['uid'] as String?;
    final seededName = (args['name'] as String?)?.trim();
    final seededPhoto = (args['photoUrl'] as String?)?.trim();
    final uid =
        userIdOverride ??
        argUid ??
        Get.find<FirebaseAuthService>().currentUser?.uid;

    if (uid == null || uid.isEmpty) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        body: Center(
          child: Text(
            'No profile to display.',
            style: AppTheme.bodyMedium.copyWith(color: AppTheme.textSecondary),
          ),
        ),
      );
    }

    final tag = 'public_profile_$uid';
    final controller = Get.isRegistered<PublicProfileController>(tag: tag)
        ? Get.find<PublicProfileController>(tag: tag)
        : Get.put(
            PublicProfileController(
              userId: uid,
              initialDisplayName: seededName,
              initialPhotoUrl: seededPhoto,
            ),
            tag: tag,
          );

    controller.applySeedData(
      displayNameSeed: seededName,
      photoUrlSeed: seededPhoto,
    );

    final isOwner = controller.isCurrentUser;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomBackground(
        child: SafeArea(
          child: Obx(
            () => controller.isLoading.value
                ? const Center(child: CircularProgressIndicator())
                : Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                          horizontal: UiScale.s(16),
                          vertical: UiScale.s(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildHeader(isOwner),
                            SizedBox(height: UiScale.s(12)),
                            _buildProfileCard(controller, isOwner: isOwner),
                            SizedBox(height: UiScale.s(14)),
                            _buildActions(controller, isOwner),
                            SizedBox(height: UiScale.s(18)),
                            _buildFriends(controller),
                            SizedBox(height: UiScale.s(18)),
                            _buildPostsSection(controller),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isOwner) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Get.back(),
          child: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: UiScale.s(22),
          ),
        ),
        SizedBox(width: UiScale.s(8)),
        const Spacer(),
        isOwner
            ? Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(UiScale.s(10)),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: IconButton(
                  icon: Icon(
                    Icons.settings_rounded, // ✅ Better icon than three dots
                    color: Colors.white,
                    size: UiScale.s(22),
                  ),
                  onPressed: () => Get.toNamed(AppRoutes.profile),
                  padding: EdgeInsets.all(UiScale.s(8)),
                  constraints: BoxConstraints(
                    minWidth: UiScale.s(40),
                    minHeight: UiScale.s(40),
                  ),
                ),
              )
            : const SizedBox.shrink(),
      ],
    );
  }

  Widget _buildProfileCard(
    PublicProfileController controller, {
    required bool isOwner,
  }) {
    final coverUrl = controller.coverPhotoUrl.value;
    final photoUrl = controller.photoUrl.value;
    final avatarUrl = _resolvedAvatarUrl(
      explicitPhotoUrl: photoUrl,
      uidSeed: controller.userId,
      nameSeed: controller.displayName.value,
    );
    final hasCover = coverUrl != null && coverUrl.trim().isNotEmpty;

    Widget coverPlaceholder({required bool showUploadPrompt}) {
      return Container(
        width: double.infinity,
        height: UiScale.s(190),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withOpacity(0.10),
              AppTheme.surfaceColor.withOpacity(0.72),
              AppTheme.buttonColor.withOpacity(0.22),
            ],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: UiScale.s(56),
                    height: UiScale.s(56),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.10),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white.withOpacity(0.14)),
                    ),
                    child: Icon(
                      Icons.image_outlined,
                      color: Colors.white.withOpacity(0.78),
                      size: UiScale.s(26),
                    ),
                  ),
                  SizedBox(height: UiScale.s(12)),
                  Text(
                    showUploadPrompt
                        ? 'Add a cover photo'
                        : 'No cover photo yet',
                    textAlign: TextAlign.center,
                    style: AppTheme.bodyMedium.copyWith(
                      color: Colors.white.withOpacity(0.82),
                      fontSize: UiScale.s(14),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            if (showUploadPrompt)
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: UiScale.s(16),
                    vertical: UiScale.s(10),
                  ),
                  color: Colors.black.withOpacity(0.35),
                  child: Text(
                    'Please upload your cover photo',
                    textAlign: TextAlign.center,
                    style: AppTheme.bodyMedium.copyWith(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: UiScale.s(13),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(UiScale.s(16)),
              child: SizedBox(
                height: UiScale.s(190),
                width: double.infinity,
                child: hasCover
                    ? AppCachedImage(
                        imageUrl: coverUrl,
                        fit: BoxFit.cover,
                        placeholder: coverPlaceholder(
                          showUploadPrompt: isOwner,
                        ),
                        errorWidget: coverPlaceholder(
                          showUploadPrompt: isOwner,
                        ),
                      )
                    : coverPlaceholder(showUploadPrompt: isOwner),
              ),
            ),
            Positioned(
              left: UiScale.s(16),
              bottom: -UiScale.s(42),
              child: Container(
                padding: EdgeInsets.all(UiScale.s(3)),
                decoration: BoxDecoration(
                  color: AppTheme.backgroundColor,
                  shape: BoxShape.circle,
                ),
                child: SizedBox(
                  width: UiScale.s(88),
                  height: UiScale.s(88),
                  child: AppCircularCachedImage(
                    imageUrl: avatarUrl,
                    size: UiScale.s(88),
                    placeholder: _avatarFallback(controller.displayName.value),
                    errorWidget: _avatarFallback(controller.displayName.value),
                  ),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: UiScale.s(62)),
        Obx(
          () => Text(
            controller.displayName.value,
            style: AppTheme.headingLarge.copyWith(
              fontSize: UiScale.s(26),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        SizedBox(height: UiScale.s(6)),
        Obx(
          () => Text(
            '${controller.friendsCount.value} friends',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
              fontSize: UiScale.s(14),
            ),
          ),
        ),
        SizedBox(height: UiScale.s(6)),
        Obx(
          () => controller.bio.value.isEmpty
              ? const SizedBox.shrink()
              : Text(
                  controller.bio.value,
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textPrimary,
                    fontSize: UiScale.s(15),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildCountsRow(PublicProfileController controller) {
    Text buildText(String value, String label) {
      return Text(
        '$value $label',
        style: AppTheme.bodyMedium.copyWith(
          color: AppTheme.textPrimary,
          fontSize: UiScale.s(14),
          fontWeight: FontWeight.w600,
        ),
      );
    }

    return Obx(
      () => Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          buildText(
            controller.postsCount.value.toString(),
            controller.postsCount.value == 1 ? 'post' : 'posts',
          ),
          buildText(
            controller.friendsCount.value.toString(),
            controller.friendsCount.value == 1 ? 'friend' : 'friends',
          ),
        ],
      ),
    );
  }

  Widget _buildActions(PublicProfileController controller, bool isOwner) {
    if (isOwner) {
      return Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: UiScale.s(170),
            maxWidth: UiScale.s(220),
          ),
          child: ElevatedButton.icon(
            onPressed: () => Get.toNamed(AppRoutes.editProfile),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black87,
              minimumSize: Size(double.infinity, UiScale.s(46)),
              padding: EdgeInsets.symmetric(
                horizontal: UiScale.s(18),
                vertical: UiScale.s(12),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(UiScale.s(14)),
              ),
            ),
            icon: Icon(Icons.edit, size: UiScale.s(18)),
            label: Text(
              'Edit profile',
              style: TextStyle(fontSize: UiScale.s(14)),
            ),
          ),
        ),
      );
    }

    return Obx(() {
      if (controller.isFriend.value) {
        return Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: controller.unfriend,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black87,
                  padding: EdgeInsets.symmetric(vertical: UiScale.s(12)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(UiScale.s(14)),
                  ),
                ),
                icon: Icon(Icons.check, size: UiScale.s(18)),
                label: Text(
                  'Friends',
                  style: TextStyle(fontSize: UiScale.s(14)),
                ),
              ),
            ),
            SizedBox(width: UiScale.s(12)),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: controller.startMessage,
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: Colors.white.withOpacity(0.8),
                    width: UiScale.s(1.4),
                  ),
                  foregroundColor: AppTheme.textPrimary,
                  padding: EdgeInsets.symmetric(vertical: UiScale.s(12)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(UiScale.s(14)),
                  ),
                ),
                icon: Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: UiScale.s(18),
                ),
                label: Text(
                  'Message',
                  style: TextStyle(fontSize: UiScale.s(14)),
                ),
              ),
            ),
          ],
        );
      }

      if (controller.hasIncomingRequest.value) {
        return Row(
          children: [
            Expanded(
              child: ElevatedButton(
                onPressed: controller.acceptIncomingRequest,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black87,
                  padding: EdgeInsets.symmetric(vertical: UiScale.s(12)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(UiScale.s(14)),
                  ),
                ),
                child: Text(
                  'Confirm',
                  style: TextStyle(fontSize: UiScale.s(14)),
                ),
              ),
            ),
            SizedBox(width: UiScale.s(12)),
            Expanded(
              child: OutlinedButton(
                onPressed: controller.declineIncomingRequest,
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: Colors.white.withOpacity(0.8),
                    width: UiScale.s(1.4),
                  ),
                  foregroundColor: AppTheme.textPrimary,
                  padding: EdgeInsets.symmetric(vertical: UiScale.s(12)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(UiScale.s(14)),
                  ),
                ),
                child: Text(
                  'Delete',
                  style: TextStyle(fontSize: UiScale.s(14)),
                ),
              ),
            ),
          ],
        );
      }

      return Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: controller.onFriendButtonPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black87,
                padding: EdgeInsets.symmetric(vertical: UiScale.s(12)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(UiScale.s(14)),
                ),
              ),
              icon: Icon(Icons.person_add_alt_1_rounded, size: UiScale.s(18)),
              label: Text(
                controller.friendRequestSent.value ? 'Requested' : 'Add Friend',
                style: TextStyle(fontSize: UiScale.s(14)),
              ),
            ),
          ),
          SizedBox(width: UiScale.s(12)),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: controller.startMessage,
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                  color: Colors.white.withOpacity(0.8),
                  width: UiScale.s(1.4),
                ),
                foregroundColor: AppTheme.textPrimary,
                padding: EdgeInsets.symmetric(vertical: UiScale.s(12)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(UiScale.s(14)),
                ),
              ),
              icon: Icon(
                Icons.chat_bubble_outline_rounded,
                size: UiScale.s(18),
              ),
              label: Text('Message', style: TextStyle(fontSize: UiScale.s(14))),
            ),
          ),
        ],
      );
    });
  }

  Widget _buildFriends(PublicProfileController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Obx(
          () => Text(
            'Friends ${controller.friendsCount.value}',
            style: AppTheme.headingMedium.copyWith(
              fontSize: UiScale.s(18),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        SizedBox(height: UiScale.s(10)),
        Obx(() {
          final friends = controller.friends.toList();
          if (friends.isEmpty) {
            return Container(
              width: double.infinity,
              padding: EdgeInsets.all(UiScale.s(14)),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor.withOpacity(0.8),
                borderRadius: BorderRadius.circular(UiScale.s(12)),
                border: Border.all(
                  color: AppTheme.buttonColor.withOpacity(0.15),
                ),
              ),
              child: Text(
                'No friends yet.',
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
            );
          }

          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: friends.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: UiScale.s(14),
              crossAxisSpacing: UiScale.s(12),
              childAspectRatio: 0.72,
            ),
            itemBuilder: (_, index) => _FriendTile(friend: friends[index]),
          );
        }),
        SizedBox(height: UiScale.s(12)),
        Obx(() {
          if (controller.friends.isEmpty) return const SizedBox.shrink();
          return SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Get.to(
                () => FriendsGridPage(
                  title: 'Friends ${controller.friendsCount.value}',
                  friends: controller.friends.toList(),
                ),
              ),
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.symmetric(vertical: UiScale.s(14)),
                side: BorderSide(
                  color: Colors.white.withOpacity(0.6),
                  width: UiScale.s(1.2),
                ),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(UiScale.s(12)),
                ),
              ),
              child: Text(
                'See all friends',
                style: TextStyle(fontSize: UiScale.s(14)),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _avatarFallback([String name = '']) {
    final initials = _initialsForName(name);
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            _avatarColorForName(initials).withOpacity(0.92),
            _avatarColorForName(initials).withOpacity(0.58),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: AppTheme.headingMedium.copyWith(
          color: Colors.white,
          fontSize: UiScale.s(24),
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildPostsSection(PublicProfileController controller) {
    return Obx(() {
      final posts = controller.posts;
      if (posts.isEmpty) {
        return Container(
          width: double.infinity,
          padding: EdgeInsets.all(UiScale.s(16)),
          decoration: BoxDecoration(
            color: AppTheme.surfaceColor.withOpacity(0.7),
            borderRadius: BorderRadius.circular(UiScale.s(14)),
            border: Border.all(color: AppTheme.buttonColor.withOpacity(0.2)),
          ),
          child: Text(
            controller.isCurrentUser
                ? 'Your gratitude posts will appear here.'
                : '${controller.displayName.value} hasn\'t shared any public gratitude yet.',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
              fontSize: UiScale.s(14),
            ),
          ),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Posts',
            style: AppTheme.headingMedium.copyWith(
              fontSize: UiScale.s(20),
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: UiScale.s(12)),
          ...posts.map(
            (post) => Padding(
              padding: EdgeInsets.only(bottom: UiScale.s(16)),
              child: GratitudePostWidget(
                post: post,
                controller: controller.gratitudeController,
              ),
            ),
          ),
        ],
      );
    });
  }
}

class _FriendTile extends StatelessWidget {
  const _FriendTile({required this.friend});

  final FriendSummary friend;

  @override
  Widget build(BuildContext context) {
    final name = friend.name.trim().isNotEmpty ? friend.name.trim() : 'Friend';
    final photo = friend.photoUrl ?? '';
    final avatarUrl = _resolvedAvatarUrl(
      explicitPhotoUrl: photo,
      uidSeed: friend.uid,
      nameSeed: name,
    );
    return GestureDetector(
      onTap: () => Get.toNamed(
        AppRoutes.userProfile,
        arguments: {'uid': friend.uid, 'name': name, 'photoUrl': photo},
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(UiScale.s(16)),
              child: Container(
                color: AppTheme.surfaceColor.withOpacity(0.7),
                child: AppCachedImage(
                  imageUrl: avatarUrl,
                  fit: BoxFit.cover,
                  placeholder: _placeholder(isLoading: true),
                  errorWidget: _placeholder(),
                ),
              ),
            ),
          ),
          SizedBox(height: UiScale.s(8)),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.bodyMedium.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: UiScale.s(14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholder({bool isLoading = false}) {
    final initials = _initialsForName(friend.name);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            _avatarColorForName(initials).withOpacity(0.92),
            _avatarColorForName(initials).withOpacity(0.56),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: isLoading
          ? SizedBox(
              width: UiScale.s(18),
              height: UiScale.s(18),
              child: const CircularProgressIndicator(),
            )
          : Text(
              initials,
              style: AppTheme.headingMedium.copyWith(
                color: Colors.white,
                fontSize: UiScale.s(24),
                fontWeight: FontWeight.w800,
              ),
            ),
    );
  }
}

String _initialsForName(String value) {
  final normalized = value.trim();
  if (normalized.isEmpty) return '?';
  final parts = normalized
      .split(RegExp(r'\s+'))
      .where((part) => part.trim().isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  return parts.take(2).map((part) => part[0].toUpperCase()).join();
}

String _resolvedAvatarUrl({
  required String? explicitPhotoUrl,
  required String uidSeed,
  required String nameSeed,
}) {
  final photo = (explicitPhotoUrl ?? '').trim();
  if (photo.isNotEmpty) return photo;

  final seed = uidSeed.trim().isNotEmpty ? uidSeed.trim() : nameSeed.trim();
  return _dicebearAvatarUrl(seed.isNotEmpty ? seed : 'friend');
}

String _dicebearAvatarUrl(String seed) {
  final normalizedSeed = Uri.encodeComponent(
    seed.trim().isEmpty ? 'friend' : seed.trim(),
  );
  return 'https://api.dicebear.com/9.x/adventurer-neutral/png?seed=$normalizedSeed&radius=50';
}

Color _avatarColorForName(String value) {
  const palette = [
    Color(0xFF4F46E5),
    Color(0xFF0EA5E9),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFEF4444),
    Color(0xFFEC4899),
  ];
  final seed = value.isEmpty ? 0 : value.codeUnits.fold(0, (a, b) => a + b);
  return palette[seed % palette.length];
}

class FriendsGridPage extends StatelessWidget {
  const FriendsGridPage({
    super.key,
    required this.title,
    required this.friends,
  });

  final String title;
  final List<FriendSummary> friends;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            color: Colors.white,
            size: UiScale.s(20),
          ),
          onPressed: Get.back,
        ),
        title: Text(title, style: TextStyle(fontSize: UiScale.s(16))),
      ),
      body: friends.isEmpty
          ? Center(
              child: Text(
                'No friends yet.',
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
            )
          : GridView.builder(
              padding: EdgeInsets.all(UiScale.s(16)),
              itemCount: friends.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: UiScale.s(14),
                crossAxisSpacing: UiScale.s(12),
                childAspectRatio: 0.72,
              ),
              itemBuilder: (_, index) => _FriendTile(friend: friends[index]),
            ),
    );
  }
}
