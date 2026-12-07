import 'package:flutter/foundation.dart';
import 'package:peace_channel/features/internships/models/internship_application.dart';
import 'package:peace_channel/features/internships/services/internship_repository.dart';

/// Manages state for the Volunteer & Internships application form.
class InternshipController extends ChangeNotifier {
  InternshipController({InternshipRepository? repository})
      : _repository = repository ?? FirestoreInternshipRepository();

  static const List<String> interestAreas = <String>[
    'Peace Club',
    'Inter Faith Meet',
    'Peer Mediation',
    'Peace Retreat',
    'Peace Knit',
    'Women Peace Builders',
    'Teachers For Peace',
    'Peace Education',
    'Peace Villages',
    'Research & Publications',
    'Success Story',
  ];

  final InternshipRepository _repository;

  bool _isSubmitting = false;
  bool _isLoadingPrefill = false;
  String? _errorMessage;
  bool _disposed = false;

  bool get isSubmitting => _isSubmitting;
  bool get isLoadingPrefill => _isLoadingPrefill;
  String? get errorMessage => _errorMessage;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  Future<VolunteerPrefill> loadPrefill() async {
    _isLoadingPrefill = true;
    _safeNotify();
    try {
      final prefill = await _repository.loadPrefill();
      if (_disposed) return prefill;
      return prefill;
    } finally {
      _isLoadingPrefill = false;
      _safeNotify();
    }
  }

  Future<bool> submit(InternshipApplication application) async {
    if (_disposed || _isSubmitting) return false;
    _isSubmitting = true;
    _errorMessage = null;
    _safeNotify();

    try {
      await _repository.submitApplication(application);
      if (_disposed) return false;
      return true;
    } catch (error) {
      if (_disposed) return false;
      _errorMessage = error
          .toString()
          .replaceFirst('Exception: ', '')
          .replaceFirst('Bad state: ', '')
          .trim();
      if (_errorMessage!.isEmpty) {
        _errorMessage = 'Failed to submit application. Please try again.';
      }
      return false;
    } finally {
      _isSubmitting = false;
      _safeNotify();
    }
  }
}
