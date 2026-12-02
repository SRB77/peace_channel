/// Data model representing an organizational partner of Peace Channel.
class PartnerModel {
  const PartnerModel({
    required this.name,
    required this.location,
    required this.description,
    required this.email,
    required this.phone,
  });

  final String name;
  final String location;
  final String description;
  final String email;
  final String phone;

  /// Null-safe factory for future Firestore `partners` collection integration.
  factory PartnerModel.fromMap(Map<String, dynamic> data) {
    return PartnerModel(
      name: (data['name'] as String?)?.trim() ?? 'Partner Organization',
      location: (data['location'] as String?)?.trim() ?? '',
      description: (data['description'] as String?)?.trim() ?? '',
      email: (data['email'] as String?)?.trim() ?? '',
      phone: (data['phone'] as String?)?.trim() ?? '',
    );
  }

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
