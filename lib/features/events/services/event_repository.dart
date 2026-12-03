import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:peace_channel/core/services/firebase_service.dart';
import 'package:peace_channel/features/events/models/event_submission.dart';

/// Contract for creating Peace Channel events and uploading event photos.
abstract interface class EventRepository {
  Future<String> createEvent(
    EventSubmission submission, {
    Uint8List? imageBytes,
    String imageExtension = 'jpg',
  });
}

/// Firebase Storage + Cloud Firestore implementation of [EventRepository].
class FirestoreEventRepository implements EventRepository {
  FirestoreEventRepository({
    this.firestore,
    this.storage,
    this.auth,
  });

  final FirebaseFirestore? firestore;
  final FirebaseStorage? storage;
  final FirebaseAuth? auth;

  FirebaseFirestore get _db => firestore ?? FirebaseFirestore.instance;
  FirebaseStorage get _storage => storage ?? FirebaseStorage.instance;
  FirebaseAuth get _firebaseAuth => auth ?? FirebaseAuth.instance;

  @override
  Future<String> createEvent(
    EventSubmission submission, {
    Uint8List? imageBytes,
    String imageExtension = 'jpg',
  }) async {
    if (!FirebaseService.isInitialized) {
      throw StateError('Firebase is not initialized. Please restart the app.');
    }

    final docRef = _db.collection('events').doc();
    var photoUrl = submission.photo;

    if (imageBytes != null && imageBytes.isNotEmpty) {
      final normalizedExt = _normalizeExtension(imageExtension);
      final fileName =
          '${DateTime.now().millisecondsSinceEpoch}.$normalizedExt';
      final storageRef = _storage.ref('events/${docRef.id}/$fileName');

      await storageRef
          .putData(
            imageBytes,
            SettableMetadata(contentType: _mimeTypeFor(normalizedExt)),
          )
          .timeout(
            const Duration(seconds: 30),
            onTimeout: () => throw TimeoutException(
              'Image upload timed out. Please check your internet connection and try again.',
            ),
          );

      photoUrl = await storageRef.getDownloadURL().timeout(
            const Duration(seconds: 15),
            onTimeout: () => throw TimeoutException(
              'Could not finalize image upload. Please try again.',
            ),
          );
    }

    final uid = _firebaseAuth.currentUser?.uid ?? submission.createdBy;
    final payload = submission.copyWith(
      photo: photoUrl,
      createdBy: uid,
    );

    await docRef.set(payload.toFirestore());
    return docRef.id;
  }

  static String _normalizeExtension(String raw) {
    final cleaned = raw.trim().toLowerCase().replaceAll('.', '');
    return switch (cleaned) {
      'png' => 'png',
      'webp' => 'webp',
      'jpeg' || 'jpg' || '' => 'jpg',
      _ => 'jpg',
    };
  }

  static String _mimeTypeFor(String ext) {
    return switch (ext) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };
  }
}
