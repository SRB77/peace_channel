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

  ResearchSubmitStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get isSubmitting => _status == ResearchSubmitStatus.submitting;

  Future<bool> submit(ResearchSubmission submission) async {
    if (isSubmitting) return false;

    _status = ResearchSubmitStatus.submitting;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.createResearch(submission);
      _status = ResearchSubmitStatus.success;
      notifyListeners();
      return true;
    } on FirebaseException catch (error) {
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
      notifyListeners();
      return false;
    } on StateError catch (error) {
      _status = ResearchSubmitStatus.error;
      _errorMessage = error.message;
      notifyListeners();
      return false;
    } catch (_) {
      _status = ResearchSubmitStatus.error;
      _errorMessage = 'Could not submit research record. Please try again.';
      notifyListeners();
      return false;
    }
  }
}
