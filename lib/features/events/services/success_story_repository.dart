import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:peace_channel/core/services/firebase_service.dart';
import 'package:peace_channel/features/events/models/success_story_submission.dart';

/// Contract for submitting Peace Channel Success Story records.
abstract interface class SuccessStoryRepository {
  Future<String> createSuccessStory(SuccessStorySubmission submission);
}

/// Cloud Firestore implementation of [SuccessStoryRepository] targeting
/// `success_stories`.
class FirestoreSuccessStoryRepository implements SuccessStoryRepository {
  FirestoreSuccessStoryRepository({
    this.firestore,
    this.auth,
  });

  final FirebaseFirestore? firestore;
  final FirebaseAuth? auth;

  FirebaseFirestore get _db => firestore ?? FirebaseFirestore.instance;
  FirebaseAuth get _firebaseAuth => auth ?? FirebaseAuth.instance;

  @override
  Future<String> createSuccessStory(SuccessStorySubmission submission) async {
    if (!FirebaseService.isInitialized) {
      throw StateError('Firebase is not initialized. Please restart the app.');
    }

    final uid = _firebaseAuth.currentUser?.uid ?? submission.createdBy;
    final payload = submission.copyWith(createdBy: uid);
    final docRef =
        await _db.collection('success_stories').add(payload.toFirestore());
    return docRef.id;
  }
}
