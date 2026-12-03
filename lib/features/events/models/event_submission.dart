import 'package:cloud_firestore/cloud_firestore.dart';

/// Immutable payload for creating a Peace Channel event document in Firestore.
///
/// Field keys match [EventModel.fromFirestore] so newly created events render
/// identically to legacy documents in the Home feed.
class EventSubmission {
  const EventSubmission({
    required this.eventType,
    required this.type,
    required this.eventName,
    required this.description,
    required this.startingDate,
    required this.endingDate,
    required this.stateName,
    required this.district,
    required this.place,
    required this.male,
    required this.female,
    this.photo = '',
    this.createdBy = '',
  });

  final String eventType;
  final String type;
  final String eventName;
  final String description;
  final DateTime startingDate;
  final DateTime endingDate;
  final String stateName;
  final String district;
  final String place;
  final int male;
  final int female;
  final String photo;
  final String createdBy;

  /// Returns a copy with updated [photo] URL and/or [createdBy] UID.
  EventSubmission copyWith({
    String? photo,
    String? createdBy,
  }) {
    return EventSubmission(
      eventType: eventType,
      type: type,
      eventName: eventName,
      description: description,
      startingDate: startingDate,
      endingDate: endingDate,
      stateName: stateName,
      district: district,
      place: place,
      male: male,
      female: female,
      photo: photo ?? this.photo,
      createdBy: createdBy ?? this.createdBy,
    );
  }

  /// Serializes this event into the exact Firestore `events` schema.
  Map<String, dynamic> toFirestore({Object? createdAt}) {
    return <String, dynamic>{
      'eventName': eventName.trim(),
      'eventType': eventType.trim(),
      'type': type.trim(),
      'description': description.trim(),
      'startingDate': Timestamp.fromDate(startingDate),
      'endingDate': Timestamp.fromDate(endingDate),
      'stateName': stateName.trim(),
      'district': district.trim(),
      'place': place.trim(),
      'male': male < 0 ? 0 : male,
      'female': female < 0 ? 0 : female,
      'photo': photo.trim(),
      'created_by': createdBy.trim(),
      'created_at': createdAt ?? FieldValue.serverTimestamp(),
    };
  }
}
