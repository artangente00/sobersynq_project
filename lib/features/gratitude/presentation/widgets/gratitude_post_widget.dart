import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

import '../../../../core/widgets/app_cached_image.dart';
import '../controllers/gratitude_controller.dart';
import '../../../profile/presentation/controllers/profile_controller.dart';
import 'gratitude_video_player_dialog.dart';

class GratitudePostWidget extends StatelessWidget {
  const GratitudePostWidget({
    super.key,
    required this.post,
    required this.controller,
  });

  final GratitudePost post;
  final GratitudeController controller;

  static const _cardGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF13233E), Color(0xFF0A1529)],
  );

  static const _innerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0F1F36), Color(0xFF0B1326)],
  );

  static const _outlineColor = Color(0xFFAABB8A);
  static const _textPrimary = Colors.white;
  static const _textSecondary = Color(0xFF9FB4D6);

  @override
  Widget build(BuildContext context) {
    controller.ensureCommentsListener(post.id);
    final hasContent = post.content.trim().isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        gradient: _cardGradient,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _outlineColor, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            if (hasContent) ...[
              const SizedBox(height: 10),
              _buildContentBubble(),
            ],
            if (post.media.isNotEmpty) ...[
              const SizedBox(height: 10),
              _buildMediaSection(context),
            ],
            const SizedBox(height: 10),
            _buildEngagementRow(),
            if (post.aiReply?.isNotEmpty == true) ...[
              const SizedBox(height: 12),
              _buildAiReply(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final isOwner = post.author == 'You';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => controller.openAuthorProfile(post),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildAvatar(),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.author,
                      style: const TextStyle(
                        color: _textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      controller.getTimestamp(post),
                      style: const TextStyle(
                        color: _textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (isOwner)
          GestureDetector(
            onTap: () => controller.deletePost(post.id),
            child: Padding(
              padding: const EdgeInsets.only(top: 2, left: 8),
              child: Icon(Icons.delete, color: Colors.red.shade300, size: 18),
            ),
          ),
      ],
    );
  }

  Widget _buildAvatar() {
    if (post.author.toLowerCase() == 'celion') {
      return Container(
        width: 48,
        height: 48,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [Color(0xFF0D2F5C), Color(0xFF0A1B38)],
          ),
          boxShadow: [
            BoxShadow(
              color: Color(0xFF00BFF3),
              blurRadius: 20,
              spreadRadius: 2,
            ),
          ],
        ),
        padding: const EdgeInsets.all(6),
        child: Image.asset('assets/icons/celion.png', fit: BoxFit.contain),
      );
    }

    if (post.author == 'You') {
      String? liveUrl;
      try {
        liveUrl = Get.find<ProfileController>().profilePhotoUrl.value;
      } catch (_) {}
      final photoUrl = (liveUrl != null && liveUrl.isNotEmpty)
          ? liveUrl
          : post.authorPhotoUrl;
      return _avatarContainer(photoUrl);
    }

    return _avatarContainer(post.authorPhotoUrl);
  }

  Widget _avatarContainer(String? photoUrl) {
    final fallback = Container(
      color: const Color(0xFF13233E),
      alignment: Alignment.center,
      child: SvgPicture.asset(
        'assets/icons/personIcon.svg',
        height: 18,
        width: 18,
        colorFilter: const ColorFilter.mode(Colors.white70, BlendMode.srcIn),
      ),
    );
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white24, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: (photoUrl != null && photoUrl.isNotEmpty)
          ? AppCachedImage(
              imageUrl: photoUrl,
              fit: BoxFit.cover,
              placeholder: fallback,
              errorWidget: fallback,
            )
          : fallback,
    );
  }

  Widget _buildContentBubble() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: _innerGradient,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color.fromRGBO(255, 255, 255, 0.18),
          width: 1,
        ),
      ),
      child: Text(
        post.content,
        style: const TextStyle(
          color: _textPrimary,
          fontSize: 15,
          height: 1.4,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildEngagementRow() {
    final comments = controller.commentsByPost[post.id] ?? [];
    final commentTotal = post.commentCount > comments.length
        ? post.commentCount
        : comments.length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _actionButton(
                iconPath: 'assets/icons/like.svg',
                label: controller.formatCount(post.hearts),
                color: _textSecondary,
                onTap: () => controller.likePost(post.id, post: post),
                onLongPress: () => controller.showLikes(post),
              ),
              const SizedBox(width: 18),
              _actionButton(
                iconPath: 'assets/icons/comment.svg',
                label: controller.formatCount(commentTotal),
                color: _textSecondary,
                onTap: _openCommentsBottomSheet,
              ),
              const SizedBox(width: 18),
              _actionButton(
                iconPath: 'assets/icons/share.svg',
                label: 'Share',
                color: _textSecondary,
                onTap: () => controller.sharePost(post),
              ),
            ],
          ),
          _likesSummary(),
        ],
      ),
    );
  }

  Widget _actionButton({
    required String iconPath,
    required String label,
    required Color color,
    required VoidCallback onTap,
    VoidCallback? onLongPress,
  }) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      behavior: HitTestBehavior.opaque,
      child: Row(
        children: [
          SvgPicture.asset(
            iconPath,
            height: 16,
            colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _likesSummary() {
    if (post.hearts == 0) return const SizedBox.shrink();
    final primary = controller.primaryLikerName(post);
    final hasOthers = post.hearts > 1;

    return GestureDetector(
      onTap: () => controller.showLikes(post),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.only(top: 8, left: 2),
        child: RichText(
          text: TextSpan(
            style: const TextStyle(color: _textSecondary, fontSize: 13),
            children: [
              const TextSpan(text: 'Liked by '),
              TextSpan(
                text: primary,
                style: const TextStyle(
                  color: _textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (hasOthers)
                const TextSpan(
                  text: ' and others',
                  style: TextStyle(
                    color: Color(0xFF6FB8FF),
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _openCommentsBottomSheet() {
    final textController = controller.commentControllerFor(post.id);
    Get.bottomSheet(
      DraggableScrollableSheet(
        initialChildSize: 0.65,
        minChildSize: 0.45,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) {
          final inset = MediaQuery.of(context).viewInsets.bottom;
          return Padding(
            padding: EdgeInsets.only(bottom: inset),
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFF0C1526),
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: const [
                        SizedBox(width: 16),
                        Icon(
                          Icons.chat_bubble_outline,
                          color: _textPrimary,
                          size: 18,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Comments',
                          style: TextStyle(
                            color: _textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                        Spacer(),
                        SizedBox(width: 16),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: Obx(() {
                        final comments =
                            controller.commentsByPost[post.id] ?? [];
                        if (comments.isEmpty) {
                          return const Center(
                            child: Text(
                              'Be the first to share encouragement.',
                              style: TextStyle(
                                color: _textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          );
                        }

                        return ListView.builder(
                          controller: scrollController,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          itemCount: comments.length,
                          itemBuilder: (_, idx) =>
                              _buildCommentTile(comments[idx]),
                        );
                      }),
                    ),
                    const SizedBox(height: 8),
                    Obx(
                      () => Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: _buildCommentInput(
                          textController,
                          controller.isCommentBusy(post.id),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  Widget _buildCommentTile(GratitudeComment comment) {
    return GestureDetector(
      onLongPress: () => _confirmDelete(comment),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFF0F1F36),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12, width: 1),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _commentAvatar(comment.authorPhotoUrl),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          comment.authorName,
                          style: const TextStyle(
                            color: _textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        controller.commentTimestamp(comment.createdAt),
                        style: const TextStyle(
                          color: _textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    comment.text,
                    style: const TextStyle(
                      color: _textPrimary,
                      fontSize: 13,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _commentAvatar(String? photoUrl) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white24, width: 1),
      ),
      child: ClipOval(
        child: photoUrl != null && photoUrl.isNotEmpty
            ? AppCachedImage(
                imageUrl: photoUrl,
                fit: BoxFit.cover,
                placeholder: _commentAvatarFallback(),
                errorWidget: _commentAvatarFallback(),
              )
            : _commentAvatarFallback(),
      ),
    );
  }

  Widget _commentAvatarFallback() {
    return const Center(
      child: Icon(Icons.chat_bubble_outline, color: _textSecondary, size: 16),
    );
  }

  Widget _buildCommentInput(TextEditingController textController, bool busy) {
    return Column(
      children: [
        TextField(
          controller: textController,
          maxLines: 3,
          minLines: 1,
          cursorColor: Colors.white,
          style: const TextStyle(color: _textPrimary, fontSize: 14),
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFF111B2E),
            hintText: 'Add a thought...',
            hintStyle: const TextStyle(color: _textSecondary, fontSize: 14),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.white24, width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color.fromRGBO(255, 255, 255, 0.6),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerRight,
          child: ElevatedButton(
            onPressed: busy ? null : () => controller.addCommentToPost(post.id),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1F88F3),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: busy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Post',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildMediaSection(BuildContext context) {
    if (post.media.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: post.media
          .map((media) => _buildMediaTile(context, media))
          .toList(),
    );
  }

  Widget _buildMediaTile(BuildContext context, GratitudeMediaAttachment media) {
    if (media.type == GratitudeMediaType.audio) {
      return _AudioNoteTile(url: media.url);
    }

    if (media.type == GratitudeMediaType.image) {
      return GestureDetector(
        onTap: () => _showImageViewer(context, media.url),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: _ResolvableImage(
            url: media.url,
            storagePath: media.storagePath,
            width: 140,
            height: 140,
          ),
        ),
      );
    }

    return _VideoThumbnailTile(
      media: media,
      onTap: () =>
          _showVideoDialog(media.url, thumbnailUrl: media.thumbnailUrl),
    );
  }

  void _showImageViewer(BuildContext context, String url) {
    Get.dialog(
      PopScope(
        canPop: true,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            fit: StackFit.expand,
            children: [
              InteractiveViewer(
                minScale: 0.9,
                maxScale: 4,
                child: Center(
                  child: AppCachedImage(
                    imageUrl: url,
                    fit: BoxFit.contain,
                    placeholder: const SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                    errorWidget: const Icon(
                      Icons.broken_image,
                      color: Colors.white54,
                      size: 48,
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8, right: 8),
                    child: Material(
                      color: Colors.black54,
                      shape: const CircleBorder(),
                      child: InkWell(
                        onTap: Get.back,
                        customBorder: const CircleBorder(),
                        child: const SizedBox(
                          width: 52,
                          height: 52,
                          child: Icon(
                            Icons.close,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      barrierColor: Colors.black87,
      barrierDismissible: true,
    );
  }

  void _showVideoDialog(String url, {String? thumbnailUrl}) {
    Get.dialog(
      GratitudeVideoPlayerDialog(videoUrl: url, thumbnailUrl: thumbnailUrl),
      barrierColor: Colors.black87,
    );
  }

  void _confirmDelete(GratitudeComment comment) {
    final currentUid = controller.currentUserId;
    if (currentUid == null || currentUid != comment.uid) return;

    Get.defaultDialog(
      title: 'Delete comment?',
      middleText: 'This cannot be undone.',
      textCancel: 'Cancel',
      textConfirm: 'Delete',
      confirmTextColor: Colors.white,
      buttonColor: Colors.redAccent,
      onConfirm: () async {
        Get.back();
        await controller.deleteComment(postId: post.id, commentId: comment.id);
      },
    );
  }

  Widget _buildAiReply() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: _innerGradient,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _outlineColor, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2, right: 10),
            child: Image.asset(
              'assets/icons/celion.png',
              width: 30,
              height: 30,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Celion',
                  style: TextStyle(
                    color: _textSecondary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  post.aiReply!,
                  style: const TextStyle(
                    color: _textPrimary,
                    fontSize: 16,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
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

class _VideoThumbnailTile extends StatefulWidget {
  const _VideoThumbnailTile({required this.media, required this.onTap});

  final GratitudeMediaAttachment media;
  final VoidCallback onTap;

  @override
  State<_VideoThumbnailTile> createState() => _VideoThumbnailTileState();
}

class _VideoThumbnailTileState extends State<_VideoThumbnailTile> {
  static const double _preloadViewportMargin = 520;

  // Shared across all tiles: keyed by video URL.
  // null value means generation was attempted but failed.
  static final Map<String, Uint8List?> _networkThumbnailCache = {};
  static final Set<String> _pendingThumbnails = {};

  ScrollPosition? _scrollPosition;
  bool _viewportCheckScheduled = false;
  bool _requestedPreload = false;
  Uint8List? _networkThumbnail;

  @override
  void initState() {
    super.initState();
    // Populate from cache synchronously if already available.
    final cached = _networkThumbnailCache[widget.media.url];
    if (cached != null) _networkThumbnail = cached;
    _scheduleViewportPreloadCheck();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextPosition = Scrollable.maybeOf(context)?.position;
    if (_scrollPosition == nextPosition) return;

    _scrollPosition?.removeListener(_scheduleViewportPreloadCheck);
    _scrollPosition = nextPosition;
    _scrollPosition?.addListener(_scheduleViewportPreloadCheck);
  }

  @override
  void didUpdateWidget(covariant _VideoThumbnailTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.media.url != widget.media.url) {
      _requestedPreload = false;
      _networkThumbnail = null;
      final cached = _networkThumbnailCache[widget.media.url];
      if (cached != null) _networkThumbnail = cached;
      _scheduleViewportPreloadCheck();
    }
  }

  @override
  void dispose() {
    _scrollPosition?.removeListener(_scheduleViewportPreloadCheck);
    super.dispose();
  }

  void _scheduleViewportPreloadCheck() {
    if (_isPreloadSatisfied || _viewportCheckScheduled) return;

    _viewportCheckScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _viewportCheckScheduled = false;
      _preloadIfNearViewport();
    });
  }

  bool get _isPreloadSatisfied {
    return _requestedPreload &&
        GratitudeVideoPlaybackCache.isCached(widget.media.url);
  }

  void _preloadIfNearViewport() {
    if (!mounted) return;

    final renderObject = context.findRenderObject();
    final mediaQuery = MediaQuery.maybeOf(context);
    if (renderObject is! RenderBox ||
        !renderObject.hasSize ||
        mediaQuery == null) {
      return;
    }

    final topLeft = renderObject.localToGlobal(Offset.zero);
    final bottom = topLeft.dy + renderObject.size.height;
    final viewportHeight = mediaQuery.size.height;
    final isNearViewport =
        bottom >= -_preloadViewportMargin &&
        topLeft.dy <= viewportHeight + _preloadViewportMargin;

    if (isNearViewport) {
      _requestPreload();
      _maybeGenerateNetworkThumbnail();
    }
  }

  void _requestPreload() {
    final url = widget.media.url.trim();
    if (url.isEmpty || _isPreloadSatisfied) return;

    _requestedPreload = true;
    GratitudeVideoPlaybackCache.preload(url);
  }

  void _maybeGenerateNetworkThumbnail() {
    // Only needed when there is no stored thumbnail URL.
    final storedUrl = widget.media.thumbnailUrl?.trim() ?? '';
    if (storedUrl.isNotEmpty) return;

    final videoUrl = widget.media.url.trim();
    if (videoUrl.isEmpty) return;

    // Already have a result (success or failure recorded).
    if (_networkThumbnailCache.containsKey(videoUrl)) {
      final cached = _networkThumbnailCache[videoUrl];
      if (cached != null && _networkThumbnail == null && mounted) {
        setState(() => _networkThumbnail = cached);
      }
      return;
    }

    if (_pendingThumbnails.contains(videoUrl)) return;
    _pendingThumbnails.add(videoUrl);
    _generateNetworkThumbnail(videoUrl);
  }

  Future<void> _generateNetworkThumbnail(String videoUrl) async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
      _networkThumbnailCache[videoUrl] = null;
      _pendingThumbnails.remove(videoUrl);
      return;
    }

    try {
      final bytes = await VideoThumbnail.thumbnailData(
        video: videoUrl,
        imageFormat: ImageFormat.JPEG,
        maxWidth: 320,
        quality: 65,
        timeMs: 0,
      );
      _networkThumbnailCache[videoUrl] = bytes;
      if (bytes != null && bytes.isNotEmpty && mounted) {
        setState(() => _networkThumbnail = bytes);
      }
    } catch (_) {
      _networkThumbnailCache[videoUrl] = null;
    } finally {
      _pendingThumbnails.remove(videoUrl);
    }
  }

  @override
  Widget build(BuildContext context) {
    final thumbnailUrl = widget.media.thumbnailUrl?.trim() ?? '';

    Widget thumbnailContent;
    if (thumbnailUrl.isNotEmpty) {
      thumbnailContent = AppCachedImage(
        imageUrl: thumbnailUrl,
        fit: BoxFit.cover,
        placeholder: _videoFallback(),
        errorWidget: _videoFallback(),
      );
    } else if (_networkThumbnail != null) {
      thumbnailContent = Image.memory(
        _networkThumbnail!,
        fit: BoxFit.cover,
        gaplessPlayback: true,
      );
    } else {
      thumbnailContent = _videoFallback();
    }

    return GestureDetector(
      onTapDown: (_) => _requestPreload(),
      onTap: widget.onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          width: 160,
          height: 110,
          child: Stack(
            fit: StackFit.expand,
            alignment: Alignment.center,
            children: [
              thumbnailContent,
              Container(color: Colors.black.withValues(alpha: 0.18)),
              const Center(
                child: Icon(
                  Icons.play_circle_fill,
                  color: Colors.white,
                  size: 38,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _videoFallback() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1F88F3), Color(0xFF7C3AED)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: const Icon(
        Icons.videocam_rounded,
        color: Colors.white54,
        size: 30,
      ),
    );
  }
}

class _AudioNoteTile extends StatefulWidget {
  const _AudioNoteTile({required this.url});
  final String url;

  @override
  State<_AudioNoteTile> createState() => _AudioNoteTileState();
}

class _AudioNoteTileState extends State<_AudioNoteTile> {
  final AudioPlayer _player = AudioPlayer();
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _isPlaying = false);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_isPlaying) {
      await _player.pause();
      setState(() => _isPlaying = false);
    } else {
      await _player.play(UrlSource(widget.url));
      setState(() => _isPlaying = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _toggle,
      child: Container(
        width: 160,
        height: 72,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
            colors: [Color(0xFF7C3AED), Color(0xFF1F88F3)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill,
              color: Colors.white,
              size: 32,
            ),
            const SizedBox(width: 8),
            const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.mic_rounded, color: Colors.white70, size: 16),
                SizedBox(height: 2),
                Text(
                  'Voice Note',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Loads an image from [url]. If that fails, fetches a fresh download URL
/// from Firebase Storage using [storagePath] and retries once.
class _ResolvableImage extends StatefulWidget {
  const _ResolvableImage({
    required this.url,
    required this.storagePath,
    this.width = 140,
    this.height = 140,
  });

  final String url;
  final String? storagePath;
  final double width;
  final double height;

  @override
  State<_ResolvableImage> createState() => _ResolvableImageState();
}

class _ResolvableImageState extends State<_ResolvableImage> {
  String _activeUrl = '';
  bool _resolving = true;

  @override
  void initState() {
    super.initState();
    _resolveUrl();
  }

  Future<void> _resolveUrl() async {
    final raw = widget.url.trim();
    final path = widget.storagePath?.trim() ?? '';

    // If it's already a valid HTTP URL, use it directly.
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      if (mounted) setState(() { _activeUrl = raw; _resolving = false; });
      return;
    }

    // Otherwise (storage path or gs:// URL), always fetch a fresh download URL.
    final fetchPath = raw.startsWith('gs://') ? '' : (raw.isNotEmpty ? raw : path);
    if (raw.startsWith('gs://')) {
      try {
        final fresh = await FirebaseStorage.instance.refFromURL(raw).getDownloadURL();
        if (mounted) setState(() { _activeUrl = fresh; _resolving = false; });
        return;
      } catch (_) {}
    }

    if (fetchPath.isNotEmpty) {
      try {
        final fresh = await FirebaseStorage.instance.ref(fetchPath).getDownloadURL();
        if (mounted) setState(() { _activeUrl = fresh; _resolving = false; });
        return;
      } catch (_) {}
    }

    if (path.isNotEmpty) {
      try {
        final fresh = await FirebaseStorage.instance.ref(path).getDownloadURL();
        if (mounted) setState(() { _activeUrl = fresh; _resolving = false; });
        return;
      } catch (_) {}
    }

    if (mounted) setState(() { _activeUrl = raw; _resolving = false; });
  }

  Future<void> _retryWithFreshUrl() async {
    final path = widget.storagePath?.trim() ?? '';
    if (path.isEmpty) return;
    setState(() => _resolving = true);
    try {
      final fresh = await FirebaseStorage.instance.ref(path).getDownloadURL();
      if (mounted) setState(() { _activeUrl = fresh; _resolving = false; });
    } catch (_) {
      if (mounted) setState(() => _resolving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loading = Container(
      color: Colors.white10,
      alignment: Alignment.center,
      child: const SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );

    return Container(
      width: widget.width,
      height: widget.height,
      color: Colors.white10,
      child: _resolving
          ? loading
          : AppCachedImage(
              imageUrl: _activeUrl,
              fit: BoxFit.cover,
              placeholder: loading,
              errorWidget: GestureDetector(
                onTap: _retryWithFreshUrl,
                child: Container(
                  color: Colors.black,
                  alignment: Alignment.center,
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.refresh, color: Colors.white54, size: 28),
                      SizedBox(height: 4),
                      Text(
                        'Tap to retry',
                        style: TextStyle(color: Colors.white38, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
