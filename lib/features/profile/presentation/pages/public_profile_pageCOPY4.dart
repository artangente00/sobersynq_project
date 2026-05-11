import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sober_synq/core/services/firebase_auth_service.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart';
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

    final controller = Get.put(
      PublicProfileController(userId: uid),
      tag: 'public_profile_$uid',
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
                            _buildProfileCard(controller),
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
        // ❌ REMOVED back button
        Text(
          isOwner ? 'Profile' : 'Community Profile',
          style: AppTheme.headingMedium.copyWith(
            fontSize: UiScale.s(20),
            fontWeight: FontWeight.w700,
          ),
        ),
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

  Widget _buildProfileCard(PublicProfileController controller) {
    final coverUrl = controller.coverPhotoUrl.value;
    final photoUrl = controller.photoUrl.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              height: UiScale.s(190),
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(UiScale.s(16)),
                image: (coverUrl != null && coverUrl.isNotEmpty)
                    ? DecorationImage(
                        image: NetworkImage(coverUrl),
                        fit: BoxFit.cover,
                      )
                    : null,
                color: AppTheme.surfaceColor.withOpacity(0.5),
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
                child: CircleAvatar(
                  radius: UiScale.s(44),
                  backgroundColor: Colors.grey.shade700,
                  backgroundImage: (photoUrl != null && photoUrl.isNotEmpty)
                      ? NetworkImage(photoUrl)
                      : null,
                  child: (photoUrl == null || photoUrl.isEmpty)
                      ? Icon(Icons.person, size: UiScale.s(42))
                      : null,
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
      return Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () => Get.toNamed(AppRoutes.editProfile),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black87,
                padding: EdgeInsets.symmetric(vertical: UiScale.s(12)),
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
          SizedBox(width: UiScale.s(12)),
          Expanded(
            child: OutlinedButton(
              onPressed: () => Get.snackbar(
                'Coming soon',
                'Public details editing will arrive in a later update.',
                snackPosition: SnackPosition.BOTTOM,
                backgroundColor: AppTheme.surfaceColor.withOpacity(0.9),
                colorText: Colors.white,
                margin: EdgeInsets.all(UiScale.s(12)),
                duration: const Duration(seconds: 2),
              ),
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
                'Edit public details',
                style: TextStyle(fontSize: UiScale.s(14)),
              ),
            ),
          ),
        ],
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

  Widget _buildAvatar(PublicProfileController controller) {
    return Obx(() {
      final url = controller.photoUrl.value;
      return Container(
        width: UiScale.s(72),
        height: UiScale.s(72),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [
              AppTheme.accentPurple.withOpacity(0.3),
              AppTheme.buttonColor.withOpacity(0.35),
            ],
          ),
          border: Border.all(
            color: AppTheme.buttonColor.withOpacity(0.4),
            width: UiScale.s(1.5),
          ),
        ),
        child: ClipOval(
          child: url != null && url.isNotEmpty
              ? Image.network(
                  url,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _avatarFallback(),
                )
              : _avatarFallback(),
        ),
      );
    });
  }

  Widget _avatarFallback() {
    return Container(
      color: Colors.black.withOpacity(0.08),
      alignment: Alignment.center,
      child: Icon(
        Icons.person,
        size: UiScale.s(34),
        color: AppTheme.textSecondary,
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
    return GestureDetector(
      onTap: () =>
          Get.toNamed(AppRoutes.userProfile, arguments: {'uid': friend.uid}),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(UiScale.s(16)),
              child: Container(
                color: AppTheme.surfaceColor.withOpacity(0.7),
                child: photo.isNotEmpty
                    ? Image.network(
                        photo,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _placeholder(),
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return _placeholder(isLoading: true);
                        },
                      )
                    : _placeholder(),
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
    return Container(
      color: Colors.grey.shade800.withOpacity(0.4),
      alignment: Alignment.center,
      child: isLoading
          ? SizedBox(
              width: UiScale.s(18),
              height: UiScale.s(18),
              child: const CircularProgressIndicator(),
            )
          : Icon(Icons.person, color: Colors.white70, size: UiScale.s(32)),
    );
  }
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
