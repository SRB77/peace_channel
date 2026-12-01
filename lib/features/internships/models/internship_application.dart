import 'package:cloud_firestore/cloud_firestore.dart';

/// Prefill data loaded from the signed-in user's profile (`users/{uid}` or
/// Firebase Auth) for the Volunteer & Internships form.
class VolunteerPrefill {
  const VolunteerPrefill({
    this.uid = '',
    this.fullName = '',
    this.email = '',
    this.phone = '',
  });

  final String uid;
  final String fullName;
  final String email;
  final String phone;
}

/// Payload for submitting a Peace Channel volunteer/internship application to
/// the Firestore `internships` collection.
class InternshipApplication {
  const InternshipApplication({
    required this.interestArea,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.address,
    required this.competency,
    required this.education,
    required this.duration,
    this.createdBy = '',
  });

  final String interestArea;
  final String fullName;
  final String email;
  final String phone;
  final String address;
  final String competency;
  final String education;
  final String duration;
  final String createdBy;

  /// Serializes using the exact legacy Firestore `internships` field names.
  Map<String, dynamic> toFirestore({DateTime? now}) {
    final timestamp = now ?? DateTime.now();
    return <String, dynamic>{
      'address': address.trim(),
      'competency': competency.trim(),
      'created_at': _formatLegacyDate(timestamp),
      'created_at_ts': FieldValue.serverTimestamp(),
      'created_by': createdBy,
      'duration': duration.trim(),
      'education': education.trim(),
      'email': email.trim(),
      'fullName': fullName.trim(),
      'interestArea': interestArea.trim(),
      'phone': phone.trim(),
    };
  }

  static String _formatLegacyDate(DateTime date) {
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
    final day = date.day;
    final suffix = switch (day % 100) {
      11 || 12 || 13 => 'th',
      _ => switch (day % 10) {
        1 => 'st',
        2 => 'nd',
        3 => 'rd',
        _ => 'th',
      },
    };
    return '$day$suffix ${months[date.month - 1]}, ${date.year}';
  }
}
