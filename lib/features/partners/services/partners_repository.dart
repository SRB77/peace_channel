import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:peace_channel/core/services/firebase_service.dart';
import 'package:peace_channel/features/partners/models/partner_model.dart';

/// Contract for loading Peace Channel partner organizations.
abstract interface class PartnersRepository {
  Future<List<PartnerModel>> fetchPartners();
}

/// Firestore-backed [PartnersRepository] reading from the `partners`
/// collection with offline cache fallback.
class FirestorePartnersRepository implements PartnersRepository {
  FirestorePartnersRepository({this.firestore});

  final FirebaseFirestore? firestore;

  FirebaseFirestore get _db => firestore ?? FirebaseFirestore.instance;

  @override
  Future<List<PartnerModel>> fetchPartners() async {
    if (!FirebaseService.isInitialized) {
      return PartnerModel.samplePartners;
    }

    final collection = _db.collection('partners');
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

    return snapshot.docs
        .map((doc) => PartnerModel.fromFirestore(doc.id, doc.data()))
        .toList(growable: false);
  }
}
