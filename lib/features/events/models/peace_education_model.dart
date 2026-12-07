import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents an e-content item from the Firestore `peace_education`
/// collection.
class PeaceEducationModel {
  const PeaceEducationModel({
    required this.id,
    required this.title,
    required this.description,
    required this.images,
    required this.links,
    this.dateLabel = '',
  });

  final String id;
  final String title;
  final String description;
  final List<String> images;
  final List<String> links;
  final String dateLabel;

  factory PeaceEducationModel.fromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    final rawDate = data['date'] ?? data['created_at'] ?? data['createdAt'];
    return PeaceEducationModel(
      id: id,
      title: _readString(data['title']),
      description: _readString(data['description']),
      images: _readStringList(data['images']),
      links: _readStringList(data['links']),
      dateLabel: _formatDateLabel(rawDate),
    );
  }

  String get displayTitle => title.isNotEmpty ? title : 'Peace Education';

  static String _readString(dynamic value) {
    if (value == null) return '';
    return value.toString().trim();
  }

  static List<String> _readStringList(dynamic value) {
    if (value is! Iterable) return const <String>[];
    return value
        .map((item) => item == null ? '' : item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }

  static const int _minEpochMs = -8640000000000000;
  static const int _maxEpochMs = 8640000000000000;

  static String _formatDateLabel(dynamic value) {
    if (value == null) return '';
    if (value is String) return value.trim();
    DateTime? date;
    if (value is Timestamp) {
      date = value.toDate();
    } else if (value is DateTime) {
      date = value;
    } else if (value is int) {
      if (value < _minEpochMs || value > _maxEpochMs) return '';
      try {
        date = DateTime.fromMillisecondsSinceEpoch(value);
      } catch (_) {
        return '';
      }
    }
    if (date == null) return '';
    const months = <String>[
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${date.day} ${months[date.month - 1]}, ${date.year}';
  }
}
