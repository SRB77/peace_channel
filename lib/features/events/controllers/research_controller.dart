import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:peace_channel/features/events/models/research_submission.dart';
import 'package:peace_channel/features/events/services/research_repository.dart';

/// Submission lifecycle states for [ResearchPublicationFormPage].
enum ResearchSubmitStatus {
  idle,
  submitting,
  success,
  error,
}

/// Manages submission state and error mapping for Research & Publications.
class ResearchController extends ChangeNotifier {
  ResearchController({ResearchRepository? repository})
      : _repository = repository ?? FirestoreResearchRepository();

  final ResearchRepository _repository;

  ResearchSubmitStatus _status = ResearchSubmitStatus.idle;
  String? _errorMessage;
  bool _disposed = false;

  ResearchSubmitStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get isSubmitting => _status == ResearchSubmitStatus.submitting;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  Future<bool> submit(ResearchSubmission submission) async {
    if (_disposed || isSubmitting) return false;

    _status = ResearchSubmitStatus.submitting;
    _errorMessage = null;
    _safeNotify();

    try {
      await _repository.createResearch(submission);
      if (_disposed) return false;
      _status = ResearchSubmitStatus.success;
      _safeNotify();
      return true;
    } on FirebaseException catch (error) {
      if (_disposed) return false;
      _status = ResearchSubmitStatus.error;
      if (error.code == 'permission-denied' || error.code == 'unauthorized') {
        _errorMessage =
            'You do not have permission to submit research records.';
      } else if (error.code == 'unavailable' ||
          error.code == 'network-request-failed') {
        _errorMessage =
            'No internet connection. Please check your network and retry.';
      } else {
        _errorMessage =
            error.message ?? 'Unable to save research record. Please try again.';
      }
      _safeNotify();
      return false;
    } on StateError catch (error) {
      if (_disposed) return false;
      _status = ResearchSubmitStatus.error;
      _errorMessage = error.message;
      _safeNotify();
      return false;
    } catch (_) {
      if (_disposed) return false;
      _status = ResearchSubmitStatus.error;
      _errorMessage = 'Could not submit research record. Please try again.';
      _safeNotify();
      return false;
    }
  }
}
