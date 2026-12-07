import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:peace_channel/core/services/firebase_service.dart';
import 'package:peace_channel/features/partners/models/partner_model.dart';

/// Data model representing a Peace Channel partner school or college.
class PartnerSchool {
  const PartnerSchool({
    this.id = '',
    required this.name,
    this.location = '',
    this.category = '',
  });

  final String id;
  final String name;
  final String location;
  final String category;

  factory PartnerSchool.fromFirestore(String id, Map<String, dynamic> data) {
    final rawName =
        data['name'] ?? data['schoolName'] ?? data['school_name'] ?? data['title'];
    final rawLocation =
        data['location'] ?? data['district'] ?? data['address'] ?? data['city'] ?? '';
    final rawCategory = data['category'] ?? data['type'] ?? '';
    return PartnerSchool(
      id: id,
      name: (rawName ?? '').toString().trim(),
      location: rawLocation.toString().trim(),
      category: rawCategory.toString().trim(),
    );
  }

  static const List<PartnerSchool> sampleSchools = [
    PartnerSchool(
      id: 'sample-1',
      name: "St. Joseph's Higher Secondary School",
      location: 'Chümoukedima, Nagaland',
      category: 'School',
    ),
    PartnerSchool(
      id: 'sample-2',
      name: 'Don Bosco Higher Secondary School',
      location: 'Dimapur, Nagaland',
      category: 'School',
    ),
    PartnerSchool(
      id: 'sample-3',
      name: 'Little Flower Higher Secondary School',
      location: 'Kohima, Nagaland',
      category: 'School',
    ),
    PartnerSchool(
      id: 'sample-4',
      name: 'Patkai Christian College',
      location: 'Chümoukedima, Nagaland',
      category: 'College',
    ),
    PartnerSchool(
      id: 'sample-5',
      name: 'Holy Cross Higher Secondary School',
      location: 'Dimapur, Nagaland',
      category: 'School',
    ),
  ];
}

/// Contract for loading Peace Channel partner organizations and schools.
abstract interface class PartnersRepository {
  Future<List<PartnerModel>> fetchPartners();
  Future<List<PartnerSchool>> fetchPartnerSchools();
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

  @override
  Future<List<PartnerSchool>> fetchPartnerSchools() async {
    if (!FirebaseService.isInitialized) {
      return PartnerSchool.sampleSchools;
    }

    final collection = _db.collection('datasets');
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

    final schools = <PartnerSchool>[];
    for (final doc in snapshot.docs) {
      final data = doc.data();
      final nested = data['schools'];
      if (nested is List) {
        for (var i = 0; i < nested.length; i++) {
          final entry = nested[i];
          if (entry is Map<String, dynamic>) {
            final parsed = PartnerSchool.fromFirestore('${doc.id}_$i', entry);
            if (parsed.name.isNotEmpty) {
              schools.add(parsed);
            }
          } else if (entry is Map) {
            final parsed = PartnerSchool.fromFirestore(
              '${doc.id}_$i',
              Map<String, dynamic>.from(entry),
            );
            if (parsed.name.isNotEmpty) {
              schools.add(parsed);
            }
          } else if (entry is String && entry.trim().isNotEmpty) {
            schools.add(PartnerSchool(id: '${doc.id}_$i', name: entry.trim()));
          }
        }
        continue;
      }

      final parsed = PartnerSchool.fromFirestore(doc.id, data);
      if (parsed.name.isNotEmpty) {
        schools.add(parsed);
      }
    }

    schools.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    return List<PartnerSchool>.unmodifiable(schools);
  }
}
