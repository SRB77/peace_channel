import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a Peace Channel event document from the Firestore `events`
/// collection.
///
/// Legacy documents created by the earlier Expo app may contain `null`,
/// missing, or inconsistently typed fields (for example, `male`/`female` stored
/// as strings or numbers, or dates stored as `Timestamp` or ISO strings).
/// [EventModel.fromFirestore] normalizes all fields safely.
class EventModel {
  const EventModel({
    required this.id,
    required this.eventName,
    required this.eventType,
    required this.type,
    required this.description,
    required this.district,
    required this.stateName,
    required this.place,
    required this.startingDate,
    required this.endingDate,
    this.startingDateLabel = '',
    required this.male,
    required this.female,
    required this.photo,
    required this.createdBy,
    required this.createdAt,
  });

  final String id;
  final String eventName;
  final String eventType;
  final String type;
  final String description;
  final String district;
  final String stateName;
  final String place;
  final DateTime? startingDate;
  final DateTime? endingDate;
  final String startingDateLabel;
  final int male;
  final int female;
  final String photo;
  final String createdBy;
  final DateTime? createdAt;

  /// Creates an [EventModel] from a Firestore document ID and data map.
  factory EventModel.fromFirestore(String id, Map<String, dynamic> data) {
    return EventModel(
      id: id,
      eventName: _readString(data['eventName']),
      eventType: _readString(data['eventType']),
      type: _readString(data['type']),
      description: _readString(data['description']),
      district: _readString(data['district']),
      stateName: _readString(data['stateName']),
      place: _readString(data['place']),
      startingDate: _readDate(data['startingDate']),
      endingDate: _readDate(data['endingDate']),
      startingDateLabel: _readString(data['startingDate']),
      male: _readInt(data['male']),
      female: _readInt(data['female']),
      photo: _readPhotoUrl(data['photo']),
      createdBy: _readString(data['created_by']),
      createdAt: _readDate(data['created_at']),
    );
  }

  /// Title safe for UI rendering.
  String get displayTitle =>
      eventName.isNotEmpty ? eventName : 'Peace Channel Event';

  /// Category label preferring `eventType`, then `type`, then a generic label.
  String get displayCategory {
    if (eventType.isNotEmpty) return eventType;
    if (type.isNotEmpty) return type;
    return 'Event';
  }

  /// Human-readable location built from non-empty `place`, `district`, and
  /// `stateName` fields.
  String get locationSummary {
    final parts = <String>[
      if (place.isNotEmpty) place,
      if (district.isNotEmpty) district,
      if (stateName.isNotEmpty) stateName,
    ];
    return parts.isNotEmpty ? parts.join(', ') : 'Location not specified';
  }

  /// Total recorded participants.
  int get totalParticipants => male + female;

  /// Formatted start date preferring parsed [startingDate] or falling back to
  /// legacy string labels (e.g. `"24th June, 2025"`).
  String get formattedStartDate {
    if (startingDate != null) return _formatDate(startingDate!);
    return startingDateLabel;
  }

  /// Formatted date or date range for cards and detail sheets.
  String get formattedDateRange {
    if (startingDate == null && endingDate == null) {
      return startingDateLabel.isNotEmpty
          ? startingDateLabel
          : 'Date to be announced';
    }
    if (startingDate != null && endingDate != null) {
      final start = _formatDate(startingDate!);
      final end = _formatDate(endingDate!);
      return start == end ? start : '$start – $end';
    }
    return _formatDate(startingDate ?? endingDate!);
  }

  static String _readString(dynamic value) {
    if (value == null) return '';
    return value.toString().trim();
  }

  static int _readInt(dynamic value) {
    if (value is int) return value < 0 ? 0 : value;
    if (value is num) return value < 0 ? 0 : value.toInt();
    if (value is String) {
      final parsed = int.tryParse(value.trim());
      if (parsed != null && parsed >= 0) return parsed;
    }
    return 0;
  }

  static String _readPhotoUrl(dynamic value) {
    if (value is String) return value.trim();
    if (value is Iterable) {
      for (final item in value) {
        final candidate = _readString(item);
        if (candidate.isNotEmpty) return candidate;
      }
    }
    return '';
  }

  static const int _minEpochMs = -8640000000000000;
  static const int _maxEpochMs = 8640000000000000;

  static DateTime? _readDate(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is int) {
      if (value < _minEpochMs || value > _maxEpochMs) return null;
      try {
        return DateTime.fromMillisecondsSinceEpoch(value);
      } catch (_) {
        return null;
      }
    }
    if (value is String && value.trim().isNotEmpty) {
      return DateTime.tryParse(value.trim());
    }
    return null;
  }

  static String _formatDate(DateTime date) {
    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}
