import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:peace_channel/features/home/models/event_model.dart';

/// A single page of events returned by [PaginatedHomeRepository.fetchEventsPage].
class EventsPage {
  const EventsPage({
    required this.items,
    this.lastCursor,
    required this.hasMore,
  });

  final List<EventModel> items;
  final Object? lastCursor;
  final bool hasMore;
}

/// Contract for loading Peace Channel events for the Home feed.
abstract interface class HomeRepository {
  Future<List<EventModel>?> fetchCachedEvents();

  Future<List<EventModel>> fetchEvents();
}

/// Optional paginated extension of [HomeRepository] for cursor-based loading.
abstract interface class PaginatedHomeRepository implements HomeRepository {
  Future<EventsPage> fetchEventsPage({int limit = 10, Object? startAfter});
}

/// Firestore-backed implementation of [PaginatedHomeRepository] reading from the
/// `events` collection with offline cache fallback.
class FirestoreHomeRepository implements PaginatedHomeRepository {
  FirestoreHomeRepository({this.firestore});

  final FirebaseFirestore? firestore;
  List<EventModel> _sortedEventsCache = const <EventModel>[];

  FirebaseFirestore get _db => firestore ?? FirebaseFirestore.instance;

  @override
  Future<List<EventModel>?> fetchCachedEvents() async {
    try {
      final snapshot = await _db.collection('events').get(
        const GetOptions(source: Source.cache),
      );
      if (snapshot.docs.isEmpty) return null;
      return _mapAndSort(snapshot).take(10).toList(growable: false);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<EventModel>> fetchEvents() async {
    final snapshot = await _getWithCacheFallback(_db.collection('events'));
    return _mapAndSort(snapshot);
  }

  @override
  Future<EventsPage> fetchEventsPage({
    int limit = 10,
    Object? startAfter,
  }) async {
    if (startAfter == null) {
      final snapshot = await _getWithCacheFallback(_db.collection('events'));
      _sortedEventsCache = _mapAndSort(snapshot);
    }

    final all = _sortedEventsCache;
    final offset = startAfter is int && startAfter >= 0 ? startAfter : 0;
    if (offset >= all.length) {
      return const EventsPage(
        items: <EventModel>[],
        lastCursor: null,
        hasMore: false,
      );
    }

    final nextOffset = (offset + limit).clamp(offset, all.length);
    final slice = all.sublist(offset, nextOffset);
    return EventsPage(
      items: slice,
      lastCursor: nextOffset < all.length ? nextOffset : null,
      hasMore: nextOffset < all.length,
    );
  }

  Future<QuerySnapshot<Map<String, dynamic>>> _getWithCacheFallback(
    Query<Map<String, dynamic>> query,
  ) async {
    try {
      return await query.get(
        const GetOptions(source: Source.serverAndCache),
      );
    } on FirebaseException {
      // Fall back to local Firestore persistence when network is unavailable
      // across low-connectivity regions.
      return query.get(
        const GetOptions(source: Source.cache),
      );
    }
  }

  List<EventModel> _mapAndSort(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    final events = snapshot.docs
        .map((doc) => EventModel.fromFirestore(doc.id, doc.data()))
        .toList();

    // Sort in Dart instead of using Firestore `orderBy('created_at')` so
    // legacy documents missing `created_at` are never silently excluded.
    events.sort((a, b) {
      final aDate = a.createdAt ?? a.startingDate;
      final bDate = b.createdAt ?? b.startingDate;
      if (aDate == null && bDate == null) return 0;
      if (aDate == null) return 1;
      if (bDate == null) return -1;
      return bDate.compareTo(aDate);
    });

    return events;
  }
}
