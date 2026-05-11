import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class AppCachedImage extends StatelessWidget {
  const AppCachedImage({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
    this.fadeInDuration = const Duration(milliseconds: 120),
    this.fadeOutDuration = Duration.zero,
    this.filterQuality = FilterQuality.medium,
  });

  final String imageUrl;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget? errorWidget;
  final Duration fadeInDuration;
  final Duration fadeOutDuration;
  final FilterQuality filterQuality;

  @override
  Widget build(BuildContext context) {
    if (imageUrl.trim().isEmpty) {
      return errorWidget ?? placeholder ?? const SizedBox.shrink();
    }

    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: fit,
      fadeInDuration: fadeInDuration,
      fadeOutDuration: fadeOutDuration,
      filterQuality: filterQuality,
      placeholder: (_, __) => placeholder ?? const _ImageSkeleton(),
      errorWidget: (_, __, ___) =>
          errorWidget ?? placeholder ?? const _ImageErrorFallback(),
    );
  }
}

class AppCircularCachedImage extends StatelessWidget {
  const AppCircularCachedImage({
    super.key,
    required this.imageUrl,
    required this.size,
    this.placeholder,
    this.errorWidget,
    this.fit = BoxFit.cover,
  });

  final String imageUrl;
  final double size;
  final Widget? placeholder;
  final Widget? errorWidget;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: AppCachedImage(
          imageUrl: imageUrl,
          fit: fit,
          placeholder: placeholder,
          errorWidget: errorWidget,
        ),
      ),
    );
  }
}

class _ImageSkeleton extends StatelessWidget {
  const _ImageSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white10,
      alignment: Alignment.center,
      child: const SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }
}

class _ImageErrorFallback extends StatelessWidget {
  const _ImageErrorFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black12,
      alignment: Alignment.center,
      child: const Icon(Icons.broken_image_outlined, color: Colors.white54),
    );
  }
}
