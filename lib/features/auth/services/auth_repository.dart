import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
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
    String? avatarPath,
  });

  Future<void> sendPasswordReset(String email);

  Future<UserProfile> fetchProfile(String uid);

  Future<UserProfile?> fetchCachedProfile(String uid);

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
    this.storage,
  });

  final FirebaseAuth? auth;
  final FirebaseFirestore? firestore;
  final FirebaseStorage? storage;

  FirebaseAuth get _auth => auth ?? FirebaseAuth.instance;
  FirebaseFirestore get _db => firestore ?? FirebaseFirestore.instance;
  FirebaseStorage get _storage => storage ?? FirebaseStorage.instance;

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
    String? avatarPath,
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

    var avatarUrl = '';
    final trimmedAvatarPath = avatarPath?.trim() ?? '';
    if (trimmedAvatarPath.isNotEmpty && FirebaseService.isInitialized) {
      try {
        final file = File(trimmedAvatarPath);
        if (await file.exists()) {
          final bytes = await file.readAsBytes();
          final storageRef = _storage.ref('users/${user.uid}/avatar.jpg');
          await storageRef
              .putData(
                bytes,
                SettableMetadata(contentType: 'image/jpeg'),
              )
              .timeout(
                const Duration(seconds: 30),
                onTimeout: () => throw TimeoutException(
                  'Avatar upload timed out.',
                ),
              );
          avatarUrl = await storageRef.getDownloadURL().timeout(
                const Duration(seconds: 15),
                onTimeout: () => throw TimeoutException(
                  'Could not finalize avatar upload.',
                ),
              );
        }
      } catch (error) {
        // Keep registration succeeding even if avatar upload fails.
        if (kDebugMode) {
          debugPrint('AuthRepository.register avatar upload failed: $error');
        }
      }
    }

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
      'dataset': avatarUrl,
      if (avatarUrl.isNotEmpty) 'avatarUrl': avatarUrl,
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
  Future<UserProfile?> fetchCachedProfile(String uid) async {
    if (!FirebaseService.isInitialized) return null;

    final currentUser = _auth.currentUser;
    final resolvedEmail = currentUser?.email ?? '';
    final resolvedName = currentUser?.displayName ?? '';

    try {
      final resolvedDoc = await _findUserDoc(
        uid,
        email: resolvedEmail,
        cacheOnly: true,
      );
      final data = resolvedDoc?.data();
      if (resolvedDoc == null || data == null) return null;

      return UserProfile.fromFirestore(
        uid,
        data,
        docId: resolvedDoc.id,
        fallbackEmail: resolvedEmail,
        fallbackName: resolvedName,
      );
    } catch (_) {
      return null;
    }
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

    final resolvedDoc = await _findUserDoc(uid, email: resolvedEmail);
    final data = resolvedDoc?.data();
    if (resolvedDoc == null || data == null) {
      return UserProfile(
        uid: uid,
        docId: uid,
        fullName: resolvedName.isNotEmpty ? resolvedName : 'Peace Channel Member',
        email: resolvedEmail,
        phone: '',
        gender: 'Male',
        isActive: true,
        role: 'member',
        isCoordinatorFlag: false,
      );
    }

    final profile = UserProfile.fromFirestore(
      uid,
      data,
      docId: resolvedDoc.id,
      fallbackEmail: resolvedEmail,
      fallbackName: resolvedName,
    );
    if (kDebugMode) {
      debugPrint(
        'AuthRepository.fetchProfile($uid): doc=${resolvedDoc.id}, '
        'name=${profile.fullName}, hasAvatar=${profile.avatarUrl.isNotEmpty}',
      );
    }
    return profile;
  }

  Future<DocumentSnapshot<Map<String, dynamic>>?> _findUserDoc(
    String uid, {
    String email = '',
    bool cacheOnly = false,
  }) async {
    Future<DocumentSnapshot<Map<String, dynamic>>?> queryWithSource(
      Source source,
    ) async {
      try {
        final byId = await _db
            .collection('users')
            .doc(uid)
            .get(GetOptions(source: source));
        if (byId.exists && byId.data() != null) return byId;
      } on FirebaseException {
        // `Source.cache` throws when the doc is absent locally; fall through
        // to the field queries below.
        if (source != Source.cache) rethrow;
      }

      // Run fallback field queries in parallel to halve lookup latency when
      // legacy user documents are keyed by an auto-generated ID.
      final futures = <Future<QuerySnapshot<Map<String, dynamic>>>>[
        _db
            .collection('users')
            .where('userID', isEqualTo: uid)
            .limit(1)
            .get(GetOptions(source: source)),
        if (email.isNotEmpty)
          _db
              .collection('users')
              .where('email', isEqualTo: email)
              .limit(1)
              .get(GetOptions(source: source)),
      ];

      final results = await Future.wait(futures);
      if (results[0].docs.isNotEmpty) return results[0].docs.first;
      if (results.length > 1 && results[1].docs.isNotEmpty) {
        return results[1].docs.first;
      }
      return null;
    }

    if (cacheOnly) {
      return queryWithSource(Source.cache);
    }

    try {
      return await queryWithSource(Source.serverAndCache);
    } on FirebaseException {
      return await queryWithSource(Source.cache);
    }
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
    final currentEmail = _auth.currentUser?.email ?? '';
    final existingDoc = await _findUserDoc(uid, email: currentEmail);
    final targetDocId = existingDoc?.id ?? uid;

    await _db.collection('users').doc(targetDocId).set(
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
