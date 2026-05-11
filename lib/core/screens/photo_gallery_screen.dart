import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../services/storage_service.dart';

class PhotoGalleryScreen extends StatefulWidget {
  final String eventId;

  const PhotoGalleryScreen({super.key, required this.eventId});

  @override
  State<PhotoGalleryScreen> createState() => _PhotoGalleryScreenState();
}

class _PhotoGalleryScreenState extends State<PhotoGalleryScreen> {
  final _storageSvc = StorageService();
  final List<String> _newUrls = [];

  bool _uploading = false;

  Future<void> _uploadPhoto() async {
    final file = await _storageSvc.pickImage();
    if (file == null) {
      return;
    }

    setState(() => _uploading = true);
    try {
      final photoId = '${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(999999)}';
      final url = await _storageSvc.uploadEventPhoto(widget.eventId, file, photoId);
      setState(() => _newUrls.add(url));
    } finally {
      if (mounted) {
        setState(() => _uploading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDF8EF),
      appBar: AppBar(
        title: const Text('Photos'),
        backgroundColor: Colors.transparent,
        foregroundColor: const Color(0xFF1B1B1B),
        actions: [
          if (_uploading)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            IconButton(icon: const Icon(Icons.add_a_photo), onPressed: _uploadPhoto),
        ],
      ),
      body: StreamBuilder<List<String>>(
        stream: _storageSvc.getEventPhotos(widget.eventId),
        builder: (ctx, snap) {
          final urls = [...(snap.data ?? []), ..._newUrls];
          if (urls.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.photo_library_outlined, size: 64, color: Color(0xFFB9B0A2)),
                  const SizedBox(height: 12),
                  const Text('No photos yet', style: TextStyle(color: Color(0xFF7C7569))),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _uploadPhoto,
                    icon: const Icon(Icons.add),
                    label: const Text('Add Photo'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF111111),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            );
          }

          return GridView.builder(
            padding: const EdgeInsets.all(10),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
            ),
            itemCount: urls.length,
            itemBuilder: (ctx, i) => ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: CachedNetworkImage(imageUrl: urls[i], fit: BoxFit.cover),
            ),
          );
        },
      ),
    );
  }
}
