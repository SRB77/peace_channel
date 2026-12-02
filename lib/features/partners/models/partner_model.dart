/// Data model representing an organizational partner of Peace Channel.
class PartnerModel {
  const PartnerModel({
    this.id = '',
    required this.name,
    required this.location,
    required this.description,
    required this.email,
    required this.phone,
    this.website = '',
  });

  final String id;
  final String name;
  final String location;
  final String description;
  final String email;
  final String phone;
  final String website;

  /// Null-safe factory for Firestore `partners` collection documents.
  factory PartnerModel.fromFirestore(String id, Map<String, dynamic> data) {
    return PartnerModel(
      id: id,
      name: (data['name'] ?? 'Partner Organization').toString().trim(),
      location: (data['location'] ?? '').toString().trim(),
      description: (data['description'] ?? '').toString().trim(),
      email: (data['email'] ?? '').toString().trim(),
      phone: (data['phone'] ?? '').toString().trim(),
      website: (data['website'] ?? '').toString().trim(),
    );
  }

  /// Null-safe factory for legacy maps.
  factory PartnerModel.fromMap(Map<String, dynamic> data) =>
      PartnerModel.fromFirestore('', data);

  /// Sample partner organizations matching `ourpartner1.jpeg` and `ourpartner2.jpeg`.
  static const List<PartnerModel> samplePartners = [
    PartnerModel(
      name: 'Bongaigaon Gana Seva Society',
      location: 'Bongaigaon, Assam',
      description:
          'BGSS is a non-profit organization established in 1998. They work '
          'primarily in the domain of education, health, senior citizens, '
          'disaster management, employment, art and culture.',
      email: 'ganasevabongaigaon@gmail.com',
      phone: '8812901901',
    ),
    PartnerModel(
      name: 'Jana Unnayan Samiti Tripura',
      location: 'Agartala, Tripura',
      description:
          'Jana Unnayan Samiti Tripura (JUST) is a registered non-profit '
          'organization working across Tripura in community development, '
          'education, livelihood, and peace building initiatives.',
      email: 'justtripura@gmail.com',
      phone: '9436120000',
    ),
    PartnerModel(
      name: 'Jirsong Asong',
      location: 'Karbi Anglong, Assam',
      description:
          'Jirsong Asong works with rural and indigenous communities in Karbi '
          'Anglong to promote youth leadership, education, health awareness, '
          'and social harmony.',
      email: 'jirsongasong@gmail.com',
      phone: '9435170000',
    ),
    PartnerModel(
      name: 'Diocesan Social Service Society',
      location: 'Imphal, Manipur',
      description:
          'Diocesan Social Service Society (DSSS) Imphal engages in relief, '
          'rehabilitation, youth empowerment, and inter-community peace '
          'initiatives across Manipur.',
      email: 'dsssimphal@gmail.com',
      phone: '9436020000',
    ),
  ];
}
