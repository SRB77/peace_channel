import 'package:flutter/foundation.dart';
import 'package:peace_channel/features/home/models/event_model.dart';
import 'package:peace_channel/features/home/services/home_repository.dart';

/// Explicit UI states required by `rules.md` Section 4.
enum HomeStatus {
  loading,
  success,
  empty,
  error,
}

/// Manages Home feed state, category filtering, and search queries.
class HomeController extends ChangeNotifier {
  HomeController({HomeRepository? repository})
      : _repository = repository ?? FirestoreHomeRepository();

  static const String allCategory = 'All';

  static const List<String> defaultCategories = <String>[
    allCategory,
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

  final HomeRepository _repository;

  HomeStatus _status = HomeStatus.loading;
  List<EventModel> _events = const <EventModel>[];
  String _selectedCategory = allCategory;
  String _searchQuery = '';
  String? _errorMessage;

  HomeStatus get status => _status;
  List<EventModel> get events => List<EventModel>.unmodifiable(_events);
  String get selectedCategory => _selectedCategory;
  String get searchQuery => _searchQuery;
  String? get errorMessage => _errorMessage;

  /// Available category chips combining standard Peace Channel categories with
  /// any additional categories present in fetched events.
  List<String> get categories {
    final result = <String>[...defaultCategories];
    final seen = result.map((c) => c.toLowerCase()).toSet();
    for (final event in _events) {
      final category = event.displayCategory;
      if (category.isNotEmpty && seen.add(category.toLowerCase())) {
        result.add(category);
      }
    }
    return List<String>.unmodifiable(result);
  }

  /// Events matching the active [selectedCategory] and [searchQuery].
  List<EventModel> get filteredEvents {
    final query = _searchQuery.trim().toLowerCase();
    return _events.where((event) {
      final matchesCategory = _selectedCategory == allCategory ||
          event.displayCategory.toLowerCase() ==
              _selectedCategory.toLowerCase() ||
          event.type.toLowerCase() == _selectedCategory.toLowerCase();

      if (!matchesCategory) return false;
      if (query.isEmpty) return true;

      return event.displayTitle.toLowerCase().contains(query) ||
          event.displayCategory.toLowerCase().contains(query) ||
          event.description.toLowerCase().contains(query) ||
          event.locationSummary.toLowerCase().contains(query);
    }).toList(growable: false);
  }

  /// Fetches cached events first for instant rendering, then refreshes from
  /// [HomeRepository] in the background and updates [status].
  Future<void> loadEvents() async {
    if (_events.isEmpty && _status != HomeStatus.loading) {
      _status = HomeStatus.loading;
      _errorMessage = null;
      notifyListeners();
    }

    var hasCachedEvents = false;
    try {
      final cached = await _repository.fetchCachedEvents();
      if (cached != null && cached.isNotEmpty) {
        hasCachedEvents = true;
        _events = cached;
        _status = HomeStatus.success;
        _errorMessage = null;
        notifyListeners();
      }
    } catch (_) {
      // Cache miss or unavailable; fall through to server fetch.
    }

    try {
      final loaded = await _repository.fetchEvents();
      _events = loaded;
      _status = loaded.isEmpty ? HomeStatus.empty : HomeStatus.success;
      _errorMessage = null;
      notifyListeners();
    } catch (error) {
      if (!hasCachedEvents && _events.isEmpty) {
        _errorMessage = _friendlyErrorMessage(error);
        _status = HomeStatus.error;
        notifyListeners();
      }
    }
  }

  /// Pull-to-refresh entry point.
  Future<void> refresh() => loadEvents();

  void selectCategory(String category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void clearFilters() {
    if (_selectedCategory == allCategory && _searchQuery.isEmpty) return;
    _selectedCategory = allCategory;
    _searchQuery = '';
    notifyListeners();
  }

  String _friendlyErrorMessage(Object error) {
    final raw = error.toString().trim();
    if (raw.isEmpty) {
      return 'Unable to load events. Please check your connection and try again.';
    }
    return raw.replaceFirst('Exception: ', '');
  }
}
