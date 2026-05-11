import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/custom_background.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../core/utils/ui_scale.dart';
import '../controllers/gratitude_controller.dart';
import '../widgets/gratitude_post_widget.dart';

const _portalGradientStops = [
  Color(0xFF4FD1FF),
  Color(0xFF7C3AED),
  Color(0xFF22C1C3),
];

class GratitudePage extends StatelessWidget {
  const GratitudePage({super.key, this.focusPostId});

  final String? focusPostId;

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(GratitudeController());
    if (focusPostId != null && focusPostId!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => controller.requestFocusOnPost(focusPostId!),
      );
    }

    // Check if we can go back (i.e., there's a previous route)
    final canGoBack = Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomBackground(
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 12),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(horizontal: UiScale.s(20)),
                      child: Column(
                        children: [
                          _buildIntroduction(context, canGoBack),
                          const SizedBox(height: 16),
                          _buildGratitudeInput(context, controller),
                          const SizedBox(height: 18),
                          _buildSharingPreferences(controller),
                          _buildPostSubtitle(),
                          const SizedBox(height: 14),
                          _buildStatistics(controller),
                          const SizedBox(height: 14),
                          _buildRecentEnergyField(controller),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIntroduction(BuildContext context, bool showBackButton) {
    return Column(
      children: [
        if (showBackButton)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: EdgeInsets.only(bottom: UiScale.s(8)),
              child: InkWell(
                onTap: () {
                  // Close any overlays first
                  Get.closeAllSnackbars();

                  // Try Navigator first, fallback to Get.back()
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  } else {
                    Get.back();
                  }
                },
                borderRadius: BorderRadius.circular(UiScale.s(12)),
                child: Container(
                  width: UiScale.s(40),
                  height: UiScale.s(40),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.arrow_back_ios_new,
                    color: Colors.white,
                    size: UiScale.s(20),
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Text(
          'Gratitude Portal',
          style: AppTheme.headingLarge.copyWith(
            fontSize: 28,
            fontWeight: FontWeight.w800,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: UiScale.s(10),
              height: UiScale.s(10),
              decoration: const BoxDecoration(
                color: Color(0xFF4FD1FF),
                shape: BoxShape.circle,
              ),
            ),
            SizedBox(width: UiScale.s(8)),
            Expanded(
              child: Text(
                "Take a moment to reflect on what you're thankful for today",
                style: TextStyle(
                  color: const Color(0xFFDFE7FF),
                  fontSize: UiScale.s(14),
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGratitudeInput(
    BuildContext context,
    GratitudeController controller,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final actionGap = UiScale.s(12.0);
        final underlineWidth = math.min(180.0, math.max(100.0, maxWidth * 0.4));

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color.fromRGBO(0, 189, 240, 0.7),
              width: 1,
            ),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF101F35), Color(0xFF0B1226)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00BDF0).withOpacity(0.16),
                blurRadius: 14,
                spreadRadius: 2,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Today I'm grateful for...",
                style: AppTheme.bodyMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: underlineWidth,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFF45C6F9),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                child: Stack(
                  children: [
                    TextField(
                      controller: controller.textController,
                      maxLines: 4,
                      minLines: 4,
                      maxLength: 1000,
                      textInputAction: TextInputAction.done,
                      style: AppTheme.bodyMedium.copyWith(
                        color: Colors.white,
                        fontSize: 18,
                        height: 1.3,
                      ),
                      decoration: InputDecoration(
                        hintText:
                            'What are you grateful for today?\nHow does it make you feel?',
                        hintStyle: AppTheme.bodyMedium.copyWith(
                          color: Colors.white70,
                          fontSize: 16,
                          height: 1.25,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                            color: Color(0xFF2C3B57),
                            width: 1.2,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                            color: Color(0xFF2C3B57),
                            width: 1.2,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        filled: false,
                        counterText: '',
                      ),
                      onChanged: (value) =>
                          controller.characterCount.value = value.length,
                    ),
                    Positioned(
                      right: 6,
                      bottom: 6,
                      child: Obx(
                        () => Text(
                          '${controller.characterCount.value}/1000 Characters',
                          style: AppTheme.caption.copyWith(
                            color: Colors.white54,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              LayoutBuilder(
                builder: (context, rowConstraints) {
                  final isTight = rowConstraints.maxWidth < 280;
                  if (isTight) {
                    return Column(
                      children: [
                        Obx(() {
                          final listening = controller.listeningState.value;
                          return _buildGradientAction(
                            iconAsset: 'assets/icons/record.svg',
                            label: 'Voice',
                            trailing: listening ? _liveBadge() : null,
                            onTapDown: (_) => controller.startVoiceInput(),
                            onTapUp: (_) => controller.stopVoiceInput(),
                            onTapCancel: controller.stopVoiceInput,
                          );
                        }),
                        SizedBox(height: UiScale.s(10)),
                        _buildGradientAction(
                          iconAsset: 'assets/icons/camera.svg',
                          label: 'Camera',
                          onTap: () => controller.openCameraCapture(),
                        ),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(
                        child: Obx(() {
                          final listening = controller.listeningState.value;
                          return _buildGradientAction(
                            iconAsset: 'assets/icons/record.svg',
                            label: 'Voice',
                            trailing: listening ? _liveBadge() : null,
                            onTapDown: (_) => controller.startVoiceInput(),
                            onTapUp: (_) => controller.stopVoiceInput(),
                            onTapCancel: controller.stopVoiceInput,
                          );
                        }),
                      ),
                      SizedBox(width: actionGap),
                      Expanded(
                        child: _buildGradientAction(
                          iconAsset: 'assets/icons/camera.svg',
                          label: 'Camera',
                          onTap: () => controller.openCameraCapture(),
                        ),
                      ),
                    ],
                  );
                },
              ),
              _buildSelectedMedia(controller),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSelectedMedia(GratitudeController controller) {
    return Obx(() {
      final media = controller.selectedMedia;
      if (media.isEmpty) return const SizedBox.shrink();

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                'Attachments (${media.length}/${GratitudeController.maxMediaAttachments})',
                style: AppTheme.bodyMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const Spacer(),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: controller.clearSelectedMedia,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Text(
                    'Clear',
                    style: AppTheme.caption.copyWith(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: media
                .map((item) => _mediaPreviewTile(item, controller))
                .toList(),
          ),
        ],
      );
    });
  }

  Widget _mediaPreviewTile(
    SelectedGratitudeMedia media,
    GratitudeController controller,
  ) {
    final isVideo = media.type == GratitudeMediaType.video;
    Widget preview;

    if (!isVideo && media.previewBytes != null) {
      preview = Image.memory(
        media.previewBytes!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        gaplessPlayback: true,
      );
    } else {
      preview = Center(
        child: Icon(
          isVideo ? Icons.videocam_rounded : Icons.photo,
          color: Colors.white70,
          size: 26,
        ),
      );
    }

    return Stack(
      children: [
        Container(
          width: 92,
          height: 92,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: const Color(0xFF00BDF0).withOpacity(0.65),
              width: 1,
            ),
            color: const Color(0xFF0B1325),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Stack(
              children: [
                Positioned.fill(child: preview),
                if (isVideo)
                  const Positioned(
                    left: 6,
                    bottom: 6,
                    child: Icon(
                      Icons.play_circle_fill_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => controller.removeSelectedMedia(media),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.65),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, size: 14, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGradientAction({
    required String iconAsset,
    required String label,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
    GestureTapDownCallback? onTapDown,
    GestureTapUpCallback? onTapUp,
    GestureTapCancelCallback? onTapCancel,
  }) {
    return GestureDetector(
      onTap: onTap,
      onTapDown: onTapDown,
      onTapUp: onTapUp,
      onTapCancel: onTapCancel,
      child: Container(
        constraints: BoxConstraints(minHeight: UiScale.s(42)),
        padding: EdgeInsets.symmetric(
          horizontal: UiScale.s(10),
          vertical: UiScale.s(6),
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(UiScale.s(18)),
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: _portalGradientStops,
          ),
          border: Border.all(
            color: Colors.white.withOpacity(0.35),
            width: UiScale.s(1.1),
          ),
          boxShadow: [
            BoxShadow(
              color: const Color.fromRGBO(0, 0, 0, 0.25),
              blurRadius: UiScale.s(12),
              offset: Offset(0, UiScale.s(6)),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(
              iconAsset,
              height: UiScale.s(16),
              width: UiScale.s(16),
              colorFilter: const ColorFilter.mode(
                Colors.white,
                BlendMode.srcIn,
              ),
            ),
            SizedBox(width: UiScale.s(6)),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.bodyMedium.copyWith(
                      color: Colors.white,
                      fontSize: UiScale.s(15),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: AppTheme.caption.copyWith(
                        color: Colors.white70,
                        fontSize: UiScale.s(10),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            if (trailing != null) ...[SizedBox(width: UiScale.s(8)), trailing],
          ],
        ),
      ),
    );
  }

  Widget _liveBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.14),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFF3B30), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: const BoxDecoration(
              color: Color(0xFFFF3B30),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'LIVE',
            style: AppTheme.caption.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSharingPreferences(GratitudeController controller) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        const gap = 12.0;
        final rawCardWidth = (maxWidth - gap) / 2;
        final cardWidth = math.min(180.0, rawCardWidth);
        final rowWidth = cardWidth * 2 + gap;
        final sidePad = math.max(0.0, (maxWidth - rowWidth) / 2);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sharing Preference',
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Obx(
              () => Column(
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: sidePad),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: cardWidth,
                          child: _sharingCard(
                            title: 'Public',
                            subtitle: 'Inspire Others',
                            icon: 'assets/icons/public.svg',
                            selected:
                                controller.selectedSharingPreference.value ==
                                'public',
                            onTap: () =>
                                controller.setSharingPreference('public'),
                          ),
                        ),
                        const SizedBox(width: gap),
                        SizedBox(
                          width: cardWidth,
                          child: _sharingCard(
                            title: 'Private',
                            subtitle: 'Just for you',
                            icon: 'assets/icons/private.svg',
                            selected:
                                controller.selectedSharingPreference.value ==
                                'private',
                            onTap: () =>
                                controller.setSharingPreference('private'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.center,
                    child: SizedBox(
                      width: cardWidth,
                      child: _postBadge(
                        label: controller.isLoading.value
                            ? 'Posting...'
                            : 'Post',
                        isLoading: controller.isLoading.value,
                        onTap: controller.isLoading.value
                            ? null
                            : controller.postToEnergyField,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _sharingCard({
    required String title,
    required String subtitle,
    required String icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 88,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? const Color(0xFF00BDF0) : const Color(0xFF12304E),
            width: selected ? 1.4 : 1.1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: const Color(0xFF00BDF0).withOpacity(0.22),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0D1D33), Color(0xFF0A1124)],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              icon,
              height: 18,
              width: 18,
              colorFilter: const ColorFilter.mode(
                Colors.white,
                BlendMode.srcIn,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: AppTheme.bodyMedium.copyWith(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: AppTheme.caption.copyWith(
                color: Colors.white70,
                fontSize: 9,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _postBadge({
    required String label,
    VoidCallback? onTap,
    bool isLoading = false,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: onTap == null ? 0.7 : 1,
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: _portalGradientStops,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color.fromRGBO(0, 0, 0, 0.25),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              else
                SvgPicture.asset(
                  'assets/icons/share.svg',
                  height: 14,
                  width: 14,
                  colorFilter: const ColorFilter.mode(
                    Colors.white,
                    BlendMode.srcIn,
                  ),
                ),
              const SizedBox(width: 8),
              Text(
                label,
                style: AppTheme.bodyMedium.copyWith(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPostSubtitle() {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        'Gratitude Creates Ripples of Positive Energy',
        style: AppTheme.caption.copyWith(color: Colors.white, fontSize: 13),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildStatistics(GratitudeController controller) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        const gap = 12.0;
        final rawCardWidth = (maxWidth - gap) / 2;
        final cardWidth = math.min(180.0, rawCardWidth);
        final rowWidth = cardWidth * 2 + gap;
        final sidePad = math.max(0.0, (maxWidth - rowWidth) / 2);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your Energy Impact',
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: sidePad),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: cardWidth,
                    child: Obx(
                      () => _statCard(
                        icon: 'assets/icons/analytics.svg',
                        value: '${controller.gratitudeShared.value}',
                        label: 'Gratitude Shared',
                      ),
                    ),
                  ),
                  const SizedBox(width: gap),
                  SizedBox(
                    width: cardWidth,
                    child: Obx(
                      () => _statCard(
                        icon: 'assets/icons/heartsreceived.svg',
                        value: '${controller.heartsReceived.value}',
                        label: 'Hearts Received',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _statCard({
    required String icon,
    required String value,
    required String label,
  }) {
    return Container(
      height: 86,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF00BDF0), width: 1),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0D1D33), Color(0xFF0A1124)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00BDF0).withOpacity(0.16),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SvgPicture.asset(
            icon,
            height: 18,
            width: 18,
            colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTheme.headingLarge.copyWith(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTheme.bodyMedium.copyWith(
              color: Colors.white70,
              fontSize: 11,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildRecentEnergyField(GratitudeController controller) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Community Gratitude Field',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Share your gratitude and inspire others',
            style: AppTheme.caption.copyWith(
              color: AppTheme.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          Obx(
            () => controller.recentPosts.isEmpty
                ? Container(
                    padding: const EdgeInsets.all(40),
                    child: Column(
                      children: [
                        Icon(
                          Icons.favorite_border,
                          color: AppTheme.textSecondary.withValues(alpha: 0.5),
                          size: 48,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No posts yet',
                          style: AppTheme.bodyMedium.copyWith(
                            color: AppTheme.textSecondary,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Be the first to share your gratitude!',
                          style: AppTheme.caption.copyWith(
                            color: AppTheme.textSecondary.withValues(
                              alpha: 0.7,
                            ),
                            fontSize: 14,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: controller.recentPosts
                        .map(
                          (post) => GratitudePostWidget(
                            key: controller.keyForPost(post.id),
                            post: post,
                            controller: controller,
                          ),
                        )
                        .toList(),
                  ),
          ),
        ],
      ),
    );
  }
}
