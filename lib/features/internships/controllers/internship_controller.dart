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

  bool get isSubmitting => _isSubmitting;
  bool get isLoadingPrefill => _isLoadingPrefill;
  String? get errorMessage => _errorMessage;

  Future<VolunteerPrefill> loadPrefill() async {
    _isLoadingPrefill = true;
    notifyListeners();
    try {
      return await _repository.loadPrefill();
    } finally {
      _isLoadingPrefill = false;
      notifyListeners();
    }
  }

  Future<bool> submit(InternshipApplication application) async {
    if (_isSubmitting) return false;
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.submitApplication(application);
      return true;
    } catch (error) {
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
      notifyListeners();
    }
  }
}
