import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class StorageService {
  final _storage = FirebaseStorage.instance;

  Future<File?> pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
    );
    return picked != null ? File(picked.path) : null;
  }

  Future<String> uploadEventCover(String eventId, File file) async {
    final ref = _storage.ref('events/$eventId/cover.jpg');
    await ref.putFile(file);
    return ref.getDownloadURL();
  }

  Future<String> uploadEventPhoto(String eventId, File file, String photoId) async {
    final ref = _storage.ref('events/$eventId/photos/$photoId.jpg');
    await ref.putFile(file);
    return ref.getDownloadURL();
  }

  Future<String> uploadCardImage(String ownerId, File file) async {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final ref = _storage.ref('cards/$ownerId/$stamp.jpg');
    await ref.putFile(file);
    return ref.getDownloadURL();
  }

  Stream<List<String>> getEventPhotos(String eventId) {
    return Stream.fromFuture(
      _storage.ref('events/$eventId/photos').listAll().then(
            (res) => Future.wait(res.items.map((r) => r.getDownloadURL())),
          ),
    );
  }
}
