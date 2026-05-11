import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

class StorageUploadResult {
  StorageUploadResult({
    required this.downloadUrl,
    required this.storagePath,
    required this.contentType,
  });

  final String downloadUrl;
  final String storagePath;
  final String contentType;
}

class StorageService extends GetxService {
  final FirebaseStorage _firebaseStorage = FirebaseStorage.instance;

  Future<StorageUploadResult> uploadGratitudeMedia({
    required String uid,
    required String fileName,
    required Uint8List data,
    required String contentType,
  }) async {
    final safeFileName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final storagePath =
        'gratitude_posts/$uid/${DateTime.now().millisecondsSinceEpoch}_$safeFileName';

    try {
      final reference = _firebaseStorage.ref(storagePath);
      final metadata = _gratitudeMediaMetadata(contentType);
      await reference.putData(data, metadata);
      final downloadUrl = await reference.getDownloadURL();

      return StorageUploadResult(
        downloadUrl: downloadUrl,
        storagePath: storagePath,
        contentType: contentType,
      );
    } on FirebaseException catch (e) {
      throw Exception('Failed to upload media: ${e.message ?? e.code}');
    } catch (e) {
      throw Exception('Failed to upload media: $e');
    }
  }

  Future<StorageUploadResult> uploadGratitudeMediaFile({
    required String uid,
    required String fileName,
    required String filePath,
    required String contentType,
  }) async {
    final name = fileName.isNotEmpty
        ? fileName
        : (filePath.isNotEmpty
              ? filePath.split(Platform.pathSeparator).last
              : 'media');
    final safeFileName = name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final storagePath =
        'gratitude_posts/$uid/${DateTime.now().millisecondsSinceEpoch}_$safeFileName';

    try {
      final reference = _firebaseStorage.ref(storagePath);
      final metadata = _gratitudeMediaMetadata(contentType);

      if (kIsWeb || filePath.isEmpty) {
        throw Exception('File path unavailable for upload.');
      }

      await reference.putFile(File(filePath), metadata);
      final downloadUrl = await reference.getDownloadURL();

      return StorageUploadResult(
        downloadUrl: downloadUrl,
        storagePath: storagePath,
        contentType: contentType,
      );
    } on FirebaseException catch (e) {
      throw Exception('Failed to upload media: ${e.message ?? e.code}');
    } catch (e) {
      throw Exception('Failed to upload media: $e');
    }
  }

  Future<StorageUploadResult> uploadProfilePhoto({
    required String uid,
    required String fileName,
    required Uint8List data,
    required String contentType,
  }) async {
    final safeFileName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final storagePath =
        'profile_photos/$uid/${DateTime.now().millisecondsSinceEpoch}_$safeFileName';

    try {
      final reference = _firebaseStorage.ref(storagePath);
      final metadata = SettableMetadata(contentType: contentType);
      await reference.putData(data, metadata);
      final downloadUrl = await reference.getDownloadURL();

      return StorageUploadResult(
        downloadUrl: downloadUrl,
        storagePath: storagePath,
        contentType: contentType,
      );
    } on FirebaseException catch (e) {
      throw Exception('Failed to upload profile photo: ${e.message ?? e.code}');
    } catch (e) {
      throw Exception('Failed to upload profile photo: $e');
    }
  }

  SettableMetadata _gratitudeMediaMetadata(String contentType) {
    final isVideo = contentType.toLowerCase().startsWith('video/');
    final maxAgeSeconds = isVideo ? 60 * 60 * 24 * 7 : 60 * 60 * 24 * 30;
    return SettableMetadata(
      contentType: contentType,
      cacheControl: 'public, max-age=$maxAgeSeconds',
    );
  }

  Future<void> deleteFile(String storagePath) async {
    if (storagePath.isEmpty) return;

    try {
      await _firebaseStorage.ref(storagePath).delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') {
        rethrow;
      }
    }
  }

  Future<void> deleteFiles(List<String> storagePaths) async {
    await Future.wait(storagePaths.map(deleteFile));
  }
}
