import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:peace_channel/core/services/firebase_service.dart';

/// Payload for submitting a Helpdesk Feedback or Suggestion entry to
/// the Firestore `helpdesk` collection.
class HelpdeskSubmission {
  const HelpdeskSubmission({
    required this.type,
    required this.name,
    required this.phone,
    required this.message,
    this.email = '',
  });

  final String type;
  final String name;
  final String phone;
  final String message;
  final String email;

  Map<String, dynamic> toFirestore({DateTime? now}) {
    final timestamp = now ?? DateTime.now();
    return <String, dynamic>{
      'added_on': _formatLegacyDate(timestamp),
      'created_at_ts': FieldValue.serverTimestamp(),
      'email': email.trim(),
      'message': message.trim(),
      'name': name.trim(),
      'phone': phone.trim(),
      'type': type.trim(),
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

/// Contract for submitting Helpdesk inquiries.
abstract interface class HelpdeskRepository {
  Future<void> submitInquiry(HelpdeskSubmission submission);
}

/// Firestore-backed [HelpdeskRepository] writing to `helpdesk`.
class FirestoreHelpdeskRepository implements HelpdeskRepository {
  FirestoreHelpdeskRepository({
    this.firestore,
    this.auth,
  });

  final FirebaseFirestore? firestore;
  final FirebaseAuth? auth;

  FirebaseFirestore get _db => firestore ?? FirebaseFirestore.instance;
  FirebaseAuth get _auth => auth ?? FirebaseAuth.instance;

  @override
  Future<void> submitInquiry(HelpdeskSubmission submission) async {
    if (!FirebaseService.isInitialized) {
      throw StateError('Firebase is not initialized. Please restart the app.');
    }

    final resolvedEmail = submission.email.trim().isNotEmpty
        ? submission.email.trim()
        : (_auth.currentUser?.email ?? '');

    final payload = HelpdeskSubmission(
      type: submission.type,
      name: submission.name,
      phone: submission.phone,
      message: submission.message,
      email: resolvedEmail,
    );

    await _db.collection('helpdesk').add(payload.toFirestore());
  }
}
