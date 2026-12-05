import 'package:cloud_firestore/cloud_firestore.dart';

/// Immutable payload for submitting a Success Story record to the Firestore
/// `success_stories` collection.
class SuccessStorySubmission {
  const SuccessStorySubmission({
    required this.title,
    required this.introduction,
    required this.background,
    required this.intervention,
    required this.transformation,
    required this.conclusion,
    this.createdBy = '',
  });

  final String title;
  final String introduction;
  final String background;
  final String intervention;
  final String transformation;
  final String conclusion;
  final String createdBy;

  SuccessStorySubmission copyWith({String? createdBy}) {
    return SuccessStorySubmission(
      title: title,
      introduction: introduction,
      background: background,
      intervention: intervention,
      transformation: transformation,
      conclusion: conclusion,
      createdBy: createdBy ?? this.createdBy,
    );
  }

  /// Serializes this entry into the Firestore `success_stories` schema.
  Map<String, dynamic> toFirestore({Object? createdAt}) {
    return <String, dynamic>{
      'title': title.trim(),
      'introduction': introduction.trim(),
      'background': background.trim(),
      'intervention': intervention.trim(),
      'transformation': transformation.trim(),
      'conclusion': conclusion.trim(),
      'created_by': createdBy.trim(),
      'created_at': createdAt ?? FieldValue.serverTimestamp(),
    };
  }
}
