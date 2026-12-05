import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:peace_channel/features/events/models/success_story_submission.dart';
import 'package:peace_channel/features/events/services/success_story_repository.dart';

/// Submission lifecycle states for [SuccessStoryFormPage].
enum SuccessStorySubmitStatus {
  idle,
  submitting,
  success,
  error,
}

/// Manages submission state and error mapping for Success Stories.
class SuccessStoryController extends ChangeNotifier {
  SuccessStoryController({SuccessStoryRepository? repository})
      : _repository = repository ?? FirestoreSuccessStoryRepository();

  final SuccessStoryRepository _repository;

  SuccessStorySubmitStatus _status = SuccessStorySubmitStatus.idle;
  String? _errorMessage;

  SuccessStorySubmitStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get isSubmitting => _status == SuccessStorySubmitStatus.submitting;

  Future<bool> submit(SuccessStorySubmission submission) async {
    if (isSubmitting) return false;

    _status = SuccessStorySubmitStatus.submitting;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.createSuccessStory(submission);
      _status = SuccessStorySubmitStatus.success;
      notifyListeners();
      return true;
    } on FirebaseException catch (error) {
      _status = SuccessStorySubmitStatus.error;
      if (error.code == 'permission-denied' || error.code == 'unauthorized') {
        _errorMessage =
            'You do not have permission to submit success stories.';
      } else if (error.code == 'unavailable' ||
          error.code == 'network-request-failed') {
        _errorMessage =
            'No internet connection. Please check your network and retry.';
      } else {
        _errorMessage =
            error.message ?? 'Unable to save success story. Please try again.';
      }
      notifyListeners();
      return false;
    } on StateError catch (error) {
      _status = SuccessStorySubmitStatus.error;
      _errorMessage = error.message;
      notifyListeners();
      return false;
    } catch (_) {
      _status = SuccessStorySubmitStatus.error;
      _errorMessage = 'Could not submit success story. Please try again.';
      notifyListeners();
      return false;
    }
  }
}
