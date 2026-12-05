import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:peace_channel/features/events/models/peace_education_model.dart';
import 'package:peace_channel/features/events/services/peace_education_repository.dart';

/// UI states for [PeaceEducationPage].
enum PeaceEducationStatus {
  loading,
  success,
  empty,
  error,
}

/// Manages loading, offline cache-first display, and refresh for Peace
/// Education content.
class PeaceEducationController extends ChangeNotifier {
  PeaceEducationController({PeaceEducationRepository? repository})
      : _repository = repository ?? FirestorePeaceEducationRepository();

  final PeaceEducationRepository _repository;

  PeaceEducationStatus _status = PeaceEducationStatus.loading;
  List<PeaceEducationModel> _items = const <PeaceEducationModel>[];
  String? _errorMessage;
  bool _disposed = false;

  PeaceEducationStatus get status => _status;
  List<PeaceEducationModel> get items => _items;
  String? get errorMessage => _errorMessage;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  Future<void> load() async {
    if (_items.isEmpty) {
      _status = PeaceEducationStatus.loading;
      _errorMessage = null;
      _safeNotify();

      final cached = await _repository.fetchCachedItems();
      if (_disposed) return;
      if (cached != null && cached.isNotEmpty) {
        _items = cached;
        _status = PeaceEducationStatus.success;
        _safeNotify();
      }
    }

    await _fetchFromServer();
  }

  Future<void> refresh() => _fetchFromServer();

  Future<void> _fetchFromServer() async {
    try {
      final fetched = await _repository.fetchItems();
      if (_disposed) return;
      _items = fetched;
      _errorMessage = null;
      _status = fetched.isEmpty
          ? PeaceEducationStatus.empty
          : PeaceEducationStatus.success;
      _safeNotify();
    } on FirebaseException catch (error) {
      if (_disposed) return;
      if (_items.isNotEmpty) return;
      _status = PeaceEducationStatus.error;
      _errorMessage = error.code == 'unavailable'
          ? 'No internet connection. Please check your network and retry.'
          : (error.message ?? 'Unable to load Peace Education content.');
      _safeNotify();
    } catch (_) {
      if (_disposed) return;
      if (_items.isNotEmpty) return;
      _status = PeaceEducationStatus.error;
      _errorMessage = 'Unable to load Peace Education content.';
      _safeNotify();
    }
  }
}
