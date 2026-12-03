import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:peace_channel/features/events/models/event_submission.dart';
import 'package:peace_channel/features/events/services/event_repository.dart';

/// Submission lifecycle states for the Create Event form.
enum CreateEventStatus {
  idle,
  submitting,
  success,
  error,
}

/// Manages validation/submission state for [CreateEventFormPage].
class CreateEventController extends ChangeNotifier {
  CreateEventController({EventRepository? repository})
      : _repository = repository ?? FirestoreEventRepository();

  final EventRepository _repository;

  CreateEventStatus _status = CreateEventStatus.idle;
  String? _errorMessage;

  CreateEventStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get isSubmitting => _status == CreateEventStatus.submitting;

  Future<bool> submit(
    EventSubmission submission, {
    Uint8List? imageBytes,
    String imageExtension = 'jpg',
  }) async {
    if (isSubmitting) return false;

    _status = CreateEventStatus.submitting;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.createEvent(
        submission,
        imageBytes: imageBytes,
        imageExtension: imageExtension,
      );
      _status = CreateEventStatus.success;
      notifyListeners();
      return true;
    } on TimeoutException catch (error) {
      _status = CreateEventStatus.error;
      _errorMessage = error.message ??
          'Connection timed out. Your form data is preserved—please try again.';
      notifyListeners();
      return false;
    } on FirebaseException catch (error) {
      _status = CreateEventStatus.error;
      _errorMessage = _friendlyFirebaseError(error);
      notifyListeners();
      return false;
    } on StateError catch (error) {
      _status = CreateEventStatus.error;
      _errorMessage = error.message;
      notifyListeners();
      return false;
    } catch (_) {
      _status = CreateEventStatus.error;
      _errorMessage = 'Could not submit event. Please try again.';
      notifyListeners();
      return false;
    }
  }

  static String _friendlyFirebaseError(FirebaseException error) {
    if (error.code == 'permission-denied' || error.code == 'unauthorized') {
      return 'You do not have permission to create events. Please sign in again.';
    }
    if (error.code == 'unavailable' || error.code == 'network-request-failed') {
      return 'No internet connection. Please check your network and retry.';
    }
    return error.message ?? 'Unable to save event. Please try again.';
  }
}
