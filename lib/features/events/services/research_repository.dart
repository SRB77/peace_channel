import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:peace_channel/core/services/firebase_service.dart';
import 'package:peace_channel/features/events/models/research_submission.dart';

/// Contract for submitting Peace Channel Research & Publications records.
abstract interface class ResearchRepository {
  Future<String> createResearch(ResearchSubmission submission);
}

/// Cloud Firestore implementation of [ResearchRepository] targeting `researches`.
class FirestoreResearchRepository implements ResearchRepository {
  FirestoreResearchRepository({
    this.firestore,
    this.auth,
  });

  final FirebaseFirestore? firestore;
  final FirebaseAuth? auth;

  FirebaseFirestore get _db => firestore ?? FirebaseFirestore.instance;
  FirebaseAuth get _firebaseAuth => auth ?? FirebaseAuth.instance;

  @override
  Future<String> createResearch(ResearchSubmission submission) async {
    if (!FirebaseService.isInitialized) {
      throw StateError('Firebase is not initialized. Please restart the app.');
    }

    final uid = _firebaseAuth.currentUser?.uid ?? submission.createdBy;
    final payload = submission.copyWith(createdBy: uid);
    final docRef = await _db.collection('researches').add(payload.toFirestore());
    return docRef.id;
  }
}
