import 'package:flutter/foundation.dart';
import 'package:peace_channel/features/partners/models/partner_model.dart';
import 'package:peace_channel/features/partners/services/partners_repository.dart';

/// Explicit UI states for the Our Partners screen (`rules.md` Section 4).
enum PartnersStatus {
  loading,
  success,
  empty,
  error,
}

/// Manages loading and refreshing Peace Channel partners from Firestore.
class PartnersController extends ChangeNotifier {
  PartnersController({PartnersRepository? repository})
      : _repository = repository ?? FirestorePartnersRepository();

  final PartnersRepository _repository;

  PartnersStatus _status = PartnersStatus.loading;
  List<PartnerModel> _partners = const <PartnerModel>[];
  String? _errorMessage;
  bool _disposed = false;

  PartnersStatus get status => _status;
  List<PartnerModel> get partners => List<PartnerModel>.unmodifiable(_partners);
  String? get errorMessage => _errorMessage;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> loadPartners() async {
    if (_disposed) return;
    _status = PartnersStatus.loading;
    _errorMessage = null;
    _safeNotify();

    try {
      final loaded = await _repository.fetchPartners();
      if (_disposed) return;
      _partners = loaded;
      _status = loaded.isEmpty ? PartnersStatus.empty : PartnersStatus.success;
    } catch (error) {
      if (_disposed) return;
      _errorMessage = error
          .toString()
          .replaceFirst('Exception: ', '')
          .trim();
      if (_errorMessage!.isEmpty) {
        _errorMessage = 'Unable to load partners. Please try again.';
      }
      _status = PartnersStatus.error;
    }
    _safeNotify();
  }

  Future<void> refresh() => loadPartners();
}
