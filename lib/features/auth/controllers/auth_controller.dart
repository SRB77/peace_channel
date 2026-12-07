import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:peace_channel/core/services/firebase_service.dart';
import 'package:peace_channel/features/auth/models/user_profile.dart';
import 'package:peace_channel/features/auth/services/auth_repository.dart';

/// Authentication lifecycle states for [AuthController].
enum AuthStatus {
  initializing,
  unauthenticated,
  authenticated,
}

/// Coordinates authentication state, profile loading, and error mapping.
class AuthController extends ChangeNotifier {
  AuthController({AuthRepository? repository, bool autoStart = true})
      : _repository = repository ?? FirebaseAuthRepository() {
    if (autoStart) {
      startListening();
    }
  }

  final AuthRepository _repository;

  StreamSubscription<String?>? _authSub;
  AuthStatus _status = AuthStatus.initializing;
  UserProfile? _profile;
  String? _latestAuthUid;
  bool _isBusy = false;
  bool _disposed = false;
  String? _errorMessage;

  AuthStatus get status => _status;
  UserProfile? get profile => _profile;
  bool get isBusy => _isBusy;
  String? get errorMessage => _errorMessage;

  /// Starts (or restarts) listening to authentication state changes.
  ///
  /// Call after `FirebaseService.initialize()` completes when the controller
  /// was constructed with `autoStart: false` or before Firebase initialized.
  void startListening() {
    if (_disposed) return;
    _authSub?.cancel();
    _authSub = _repository.authUidChanges().listen(
      (uid) => unawaited(_handleAuthUidChanged(uid)),
      onError: (_) {
        if (_disposed) return;
        _latestAuthUid = null;
        _profile = null;
        _status = AuthStatus.unauthenticated;
        notifyListeners();
      },
    );
  }

  Future<void> _handleAuthUidChanged(String? uid) async {
    _latestAuthUid = uid;
    if (uid == null || uid.isEmpty) {
      _profile = null;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }

    // Avoid overwriting a profile just loaded by signIn() or register().
    if (_status == AuthStatus.authenticated &&
        _profile != null &&
        _profile!.uid == uid) {
      return;
    }

    // Emit authenticated immediately from local Firestore cache when available,
    // then refresh from the server in the background.
    UserProfile? cached;
    try {
      cached = await _repository.fetchCachedProfile(uid);
    } catch (_) {
      cached = null;
    }
    if (_disposed || _latestAuthUid != uid) return;

    if (cached != null) {
      _profile = cached;
      _status = AuthStatus.authenticated;
      notifyListeners();
      unawaited(_refreshProfileFromServer(uid));
      return;
    }

    // Even on a cold cache miss (e.g. fresh install), emit authenticated
    // immediately from FirebaseAuth.currentUser so startup is never blocked on
    // a Firestore network round-trip, then hydrate from the server in the
    // background.
    final currentUser = FirebaseService.isInitialized
        ? FirebaseAuth.instance.currentUser
        : null;
    _profile = UserProfile(
      uid: uid,
      docId: uid,
      fullName: currentUser?.displayName?.trim().isNotEmpty == true
          ? currentUser!.displayName!.trim()
          : 'Peace Channel Member',
      email: currentUser?.email ?? '',
      phone: '',
      gender: 'Male',
      isActive: true,
      role: 'member',
      isCoordinatorFlag: false,
    );
    _status = AuthStatus.authenticated;
    notifyListeners();
    unawaited(_refreshProfileFromServer(uid));
  }

  Future<void> _refreshProfileFromServer(String uid) async {
    try {
      final fresh = await _repository.fetchProfile(uid);
      if (_disposed || _latestAuthUid != uid) return;
      if (_profile == null || !_profilesEqual(_profile!, fresh)) {
        _profile = fresh;
        _status = AuthStatus.authenticated;
        notifyListeners();
      }
    } catch (error) {
      if (kDebugMode) {
        debugPrint(
          'AuthController._refreshProfileFromServer($uid) error: $error',
        );
      }
    }
  }

  bool _profilesEqual(UserProfile a, UserProfile b) {
    return a.uid == b.uid &&
        a.docId == b.docId &&
        a.fullName == b.fullName &&
        a.email == b.email &&
        a.phone == b.phone &&
        a.gender == b.gender &&
        a.isActive == b.isActive &&
        a.role == b.role &&
        a.isCoordinatorFlag == b.isCoordinatorFlag &&
        a.avatarUrl == b.avatarUrl;
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    if (_isBusy) return false;
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await _repository.signIn(email: email, password: password);
      _status = AuthStatus.authenticated;
      return true;
    } catch (error) {
      _errorMessage = _mapAuthError(error);
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    required String phone,
    required String gender,
    String? avatarPath,
  }) async {
    if (_isBusy) return false;
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await _repository.register(
        fullName: fullName,
        email: email,
        password: password,
        phone: phone,
        gender: gender,
        avatarPath: avatarPath,
      );
      _status = AuthStatus.authenticated;
      return true;
    } catch (error) {
      _errorMessage = _mapAuthError(error);
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    if (_isBusy) return false;
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.sendPasswordReset(email);
      return true;
    } catch (error) {
      _errorMessage = _mapAuthError(error);
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> updateProfile({
    required String fullName,
    required String phone,
    required String gender,
  }) async {
    final uid = _profile?.uid ?? _repository.currentUid;
    if (uid == null || uid.isEmpty) {
      _errorMessage = 'Please sign in to update your profile.';
      notifyListeners();
      return false;
    }
    if (_isBusy) return false;

    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await _repository.updateProfile(
        uid: uid,
        fullName: fullName,
        phone: phone,
        gender: gender,
      );
      return true;
    } catch (error) {
      _errorMessage = _mapAuthError(error);
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _repository.signOut();
      _profile = null;
      _status = AuthStatus.unauthenticated;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  String _mapAuthError(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Invalid email or password. Please try again.';
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'email-already-in-use':
          return 'An account with this email already exists.';
        case 'weak-password':
          return 'Password must be at least 6 characters.';
        case 'network-request-failed':
          return 'No internet connection. Please check your network.';
        case 'too-many-requests':
          return 'Too many attempts. Please wait a moment and try again.';
        default:
          return error.message ?? 'Authentication failed. Please try again.';
      }
    }
    final text = error
        .toString()
        .replaceFirst('Exception: ', '')
        .replaceFirst('Bad state: ', '')
        .trim();
    return text.isNotEmpty ? text : 'Authentication failed. Please try again.';
  }

  @override
  void dispose() {
    _disposed = true;
    _authSub?.cancel();
    super.dispose();
  }
}
