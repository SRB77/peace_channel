import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:peace_channel/features/home/models/event_model.dart';

/// Contract for loading Peace Channel events for the Home feed.
abstract interface class HomeRepository {
  Future<List<EventModel>?> fetchCachedEvents();

  Future<List<EventModel>> fetchEvents();
}

/// Firestore-backed implementation of [HomeRepository] reading from the
/// `events` collection with offline cache fallback.
class FirestoreHomeRepository implements HomeRepository {
  FirestoreHomeRepository({this.firestore});

  final FirebaseFirestore? firestore;

  FirebaseFirestore get _db => firestore ?? FirebaseFirestore.instance;

  @override
  Future<List<EventModel>?> fetchCachedEvents() async {
    try {
      final snapshot = await _db.collection('events').get(
        const GetOptions(source: Source.cache),
      );
      if (snapshot.docs.isEmpty) return null;
      return _mapAndSort(snapshot);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<EventModel>> fetchEvents() async {
    final collection = _db.collection('events');

    QuerySnapshot<Map<String, dynamic>> snapshot;
    try {
      snapshot = await collection.get(
        const GetOptions(source: Source.serverAndCache),
      );
    } on FirebaseException {
      // Fall back to local Firestore persistence when network is unavailable
      // across low-connectivity regions.
      snapshot = await collection.get(
        const GetOptions(source: Source.cache),
      );
    }

    return _mapAndSort(snapshot);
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
