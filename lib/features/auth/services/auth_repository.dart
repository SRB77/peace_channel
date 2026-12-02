import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:peace_channel/core/services/firebase_service.dart';
import 'package:peace_channel/features/auth/models/user_profile.dart';

/// Contract for Peace Channel authentication and `users/{uid}` profile sync.
abstract interface class AuthRepository {
  Stream<String?> authUidChanges();

  String? get currentUid;

  Future<UserProfile> signIn({
    required String email,
    required String password,
  });

  Future<UserProfile> register({
    required String fullName,
    required String email,
    required String password,
    required String phone,
    required String gender,
  });

  Future<void> sendPasswordReset(String email);

  Future<UserProfile> fetchProfile(String uid);

  Future<UserProfile> updateProfile({
    required String uid,
    required String fullName,
    required String phone,
    required String gender,
  });

  Future<void> signOut();
}

/// Firebase Auth + Cloud Firestore implementation of [AuthRepository].
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    this.auth,
    this.firestore,
  });

  final FirebaseAuth? auth;
  final FirebaseFirestore? firestore;

  FirebaseAuth get _auth => auth ?? FirebaseAuth.instance;
  FirebaseFirestore get _db => firestore ?? FirebaseFirestore.instance;

  @override
  Stream<String?> authUidChanges() {
    if (!FirebaseService.isInitialized) {
      return Stream<String?>.value(null);
    }
    return _auth.authStateChanges().map((user) => user?.uid);
  }

  @override
  String? get currentUid =>
      FirebaseService.isInitialized ? _auth.currentUser?.uid : null;

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    _ensureInitialized();
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('Sign in succeeded but no user was returned.');
    }
    return fetchProfile(
      user.uid,
      fallbackEmail: user.email ?? email.trim(),
      fallbackName: user.displayName ?? '',
    );
  }

  @override
  Future<UserProfile> register({
    required String fullName,
    required String email,
    required String password,
    required String phone,
    required String gender,
  }) async {
    _ensureInitialized();
    final trimmedEmail = email.trim();
    final trimmedName = fullName.trim();
    final trimmedPhone = phone.trim();

    final credential = await _auth.createUserWithEmailAndPassword(
      email: trimmedEmail,
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('Account created but no user was returned.');
    }

    await user.updateDisplayName(trimmedName);

    // Store only safe profile fields; never write plaintext passwords to
    // Firestore.
    final now = DateTime.now();
    final payload = <String, dynamic>{
      'userID': user.uid,
      'fullName': trimmedName,
      'email': trimmedEmail,
      'phone': trimmedPhone,
      'gender': gender,
      'isActive': true,
      'role': 'member',
      'dataset': '',
      'date_created': '${now.day}/${now.month}/${now.year}',
      'created_at_ts': FieldValue.serverTimestamp(),
    };

    await _db.collection('users').doc(user.uid).set(payload);
    return UserProfile.fromFirestore(
      user.uid,
      payload,
      fallbackEmail: trimmedEmail,
      fallbackName: trimmedName,
    );
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    _ensureInitialized();
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  @override
  Future<UserProfile> fetchProfile(
    String uid, {
    String fallbackEmail = '',
    String fallbackName = '',
  }) async {
    if (!FirebaseService.isInitialized) {
      return UserProfile(
        uid: uid,
        fullName: fallbackName.isNotEmpty ? fallbackName : 'Peace Channel Member',
        email: fallbackEmail,
        phone: '',
        gender: 'Male',
        isActive: true,
        role: 'member',
        isCoordinatorFlag: false,
      );
    }

    final currentUser = _auth.currentUser;
    final resolvedEmail = fallbackEmail.isNotEmpty
        ? fallbackEmail
        : (currentUser?.email ?? '');
    final resolvedName = fallbackName.isNotEmpty
        ? fallbackName
        : (currentUser?.displayName ?? '');

    DocumentSnapshot<Map<String, dynamic>> doc;
    try {
      doc = await _db.collection('users').doc(uid).get(
            const GetOptions(source: Source.serverAndCache),
          );
    } on FirebaseException {
      doc = await _db.collection('users').doc(uid).get(
            const GetOptions(source: Source.cache),
          );
    }

    final data = doc.data();
    if (data == null) {
      return UserProfile(
        uid: uid,
        fullName: resolvedName.isNotEmpty ? resolvedName : 'Peace Channel Member',
        email: resolvedEmail,
        phone: '',
        gender: 'Male',
        isActive: true,
        role: 'member',
        isCoordinatorFlag: false,
      );
    }

    return UserProfile.fromFirestore(
      uid,
      data,
      fallbackEmail: resolvedEmail,
      fallbackName: resolvedName,
    );
  }

  @override
  Future<UserProfile> updateProfile({
    required String uid,
    required String fullName,
    required String phone,
    required String gender,
  }) async {
    _ensureInitialized();
    final trimmedName = fullName.trim();
    final trimmedPhone = phone.trim();

    await _db.collection('users').doc(uid).set(
      <String, dynamic>{
        'userID': uid,
        'fullName': trimmedName,
        'phone': trimmedPhone,
        'gender': gender,
        'updated_at_ts': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    final user = _auth.currentUser;
    if (user != null && user.uid == uid) {
      await user.updateDisplayName(trimmedName);
    }

    return fetchProfile(uid, fallbackName: trimmedName);
  }

  @override
  Future<void> signOut() async {
    if (!FirebaseService.isInitialized) return;
    await _auth.signOut();
  }

  void _ensureInitialized() {
    if (!FirebaseService.isInitialized) {
      throw StateError('Firebase is not initialized. Please restart the app.');
    }
  }
}
