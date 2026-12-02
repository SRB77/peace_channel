import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:peace_channel/core/services/firebase_service.dart';
import 'package:peace_channel/features/internships/models/internship_application.dart';

/// Contract for loading volunteer prefill data and submitting applications.
abstract interface class InternshipRepository {
  Future<VolunteerPrefill> loadPrefill();

  Future<void> submitApplication(InternshipApplication application);
}

/// Firestore-backed [InternshipRepository] reading `users/{uid}` for optional
/// prefill and writing submissions to the `internships` collection.
class FirestoreInternshipRepository implements InternshipRepository {
  FirestoreInternshipRepository({
    this.firestore,
    this.auth,
  });

  final FirebaseFirestore? firestore;
  final FirebaseAuth? auth;

  FirebaseFirestore get _db => firestore ?? FirebaseFirestore.instance;
  FirebaseAuth get _firebaseAuth => auth ?? FirebaseAuth.instance;

  @override
  Future<VolunteerPrefill> loadPrefill() async {
    if (!FirebaseService.isInitialized) {
      return const VolunteerPrefill();
    }

    final user = _firebaseAuth.currentUser;
    if (user == null) {
      return const VolunteerPrefill();
    }

    try {
      var doc = await _db.collection('users').doc(user.uid).get();
      var data = doc.data();
      if (data == null) {
        final byUid = await _db
            .collection('users')
            .where('userID', isEqualTo: user.uid)
            .limit(1)
            .get();
        if (byUid.docs.isNotEmpty) {
          data = byUid.docs.first.data();
        }
      }
      if (data == null) {
        return VolunteerPrefill(
          uid: user.uid,
          fullName: user.displayName ?? '',
          email: user.email ?? '',
        );
      }
      return VolunteerPrefill(
        uid: user.uid,
        fullName: (data['fullName'] ?? data['name'] ?? user.displayName ?? '')
            .toString()
            .trim(),
        email: (data['email'] ?? user.email ?? '').toString().trim(),
        phone: (data['phone'] ?? '').toString().trim(),
      );
    } on FirebaseException {
      return VolunteerPrefill(
        uid: user.uid,
        fullName: user.displayName ?? '',
        email: user.email ?? '',
      );
    }
  }

  @override
  Future<void> submitApplication(InternshipApplication application) async {
    if (!FirebaseService.isInitialized) {
      throw StateError('Firebase is not initialized. Please restart the app.');
    }

    final uid = _firebaseAuth.currentUser?.uid ?? application.createdBy;
    final payload = InternshipApplication(
      interestArea: application.interestArea,
      fullName: application.fullName,
      email: application.email,
      phone: application.phone,
      address: application.address,
      competency: application.competency,
      education: application.education,
      duration: application.duration,
      createdBy: uid,
    );

    await _db.collection('internships').add(payload.toFirestore());
  }
}
