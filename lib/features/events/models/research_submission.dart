import 'package:cloud_firestore/cloud_firestore.dart';

/// Immutable payload for submitting a Research & Publications record to the
/// Firestore `researches` collection.
class ResearchSubmission {
  const ResearchSubmission({
    required this.serialNumber,
    required this.researchTitle,
    required this.bookName,
    required this.authorName,
    required this.publishedBy,
    required this.yearOfPublication,
    this.createdBy = '',
  });

  final String serialNumber;
  final String researchTitle;
  final String bookName;
  final String authorName;
  final String publishedBy;
  final String yearOfPublication;
  final String createdBy;

  ResearchSubmission copyWith({String? createdBy}) {
    return ResearchSubmission(
      serialNumber: serialNumber,
      researchTitle: researchTitle,
      bookName: bookName,
      authorName: authorName,
      publishedBy: publishedBy,
      yearOfPublication: yearOfPublication,
      createdBy: createdBy ?? this.createdBy,
    );
  }

  /// Serializes this entry into the Firestore `researches` schema.
  Map<String, dynamic> toFirestore({Object? createdAt}) {
    return <String, dynamic>{
      'serialNumber': serialNumber.trim(),
      'researchTitle': researchTitle.trim(),
      'bookName': bookName.trim(),
      'authorName': authorName.trim(),
      'publishedBy': publishedBy.trim(),
      'yearOfPublication': yearOfPublication.trim(),
      'created_by': createdBy.trim(),
      'created_at': createdAt ?? FieldValue.serverTimestamp(),
    };
  }
}
