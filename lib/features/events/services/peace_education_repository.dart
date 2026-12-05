import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:peace_channel/core/services/firebase_service.dart';
import 'package:peace_channel/features/events/models/peace_education_model.dart';

/// Contract for loading Peace Education e-content from Firestore.
abstract interface class PeaceEducationRepository {
  Future<List<PeaceEducationModel>?> fetchCachedItems();

  Future<List<PeaceEducationModel>> fetchItems();
}

/// Cloud Firestore implementation of [PeaceEducationRepository] reading from
/// the `peace_education` collection with offline cache fallback.
class FirestorePeaceEducationRepository implements PeaceEducationRepository {
  FirestorePeaceEducationRepository({this.firestore});

  final FirebaseFirestore? firestore;

  FirebaseFirestore get _db => firestore ?? FirebaseFirestore.instance;

  @override
  Future<List<PeaceEducationModel>?> fetchCachedItems() async {
    if (!FirebaseService.isInitialized) return null;
    try {
      final snapshot = await _db.collection('peace_education').get(
            const GetOptions(source: Source.cache),
          );
      if (snapshot.docs.isEmpty) return null;
      return _map(snapshot);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<PeaceEducationModel>> fetchItems() async {
    if (!FirebaseService.isInitialized) {
      return const <PeaceEducationModel>[];
    }

    final collection = _db.collection('peace_education');
    QuerySnapshot<Map<String, dynamic>> snapshot;
    try {
      snapshot = await collection.get(
        const GetOptions(source: Source.serverAndCache),
      );
    } on FirebaseException {
      snapshot = await collection.get(
        const GetOptions(source: Source.cache),
      );
    }

    return _map(snapshot);
  }

  List<PeaceEducationModel> _map(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    return snapshot.docs
        .map((doc) => PeaceEducationModel.fromFirestore(doc.id, doc.data()))
        .toList(growable: false);
  }
}
