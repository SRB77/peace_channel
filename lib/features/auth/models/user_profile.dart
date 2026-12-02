/// Authenticated Peace Channel user profile from Firestore `users/{uid}`.
///
/// Legacy documents may omit `role` or `isCoordinator` and rely on `isActive`,
/// and may store a plaintext `password` field—this model intentionally never
/// reads or writes `password`.
class UserProfile {
  const UserProfile({
    required this.uid,
    this.docId = '',
    required this.fullName,
    required this.email,
    required this.phone,
    required this.gender,
    required this.isActive,
    required this.role,
    required this.isCoordinatorFlag,
    this.avatarUrl = '',
  });

  final String uid;
  final String docId;
  final String fullName;
  final String email;
  final String phone;
  final String gender;
  final bool isActive;
  final String role;
  final bool? isCoordinatorFlag;
  final String avatarUrl;

  factory UserProfile.fromFirestore(
    String uid,
    Map<String, dynamic> data, {
    String? docId,
    String fallbackEmail = '',
    String fallbackName = '',
  }) {
    final rawName =
        (data['fullName'] ?? data['name'] ?? data['displayName'] ?? fallbackName)
            .toString()
            .trim();
    final rawEmail = (data['email'] ?? fallbackEmail).toString().trim();
    final rawPhone =
        (data['phone'] ?? data['phoneNumber'] ?? data['mobile'] ?? '')
            .toString()
            .trim();
    final rawGender = (data['gender'] ?? 'Male').toString().trim();
    final rawRole = (data['role'] ?? '').toString().trim();
    final rawDataset = (data['dataset'] ??
            data['avatarUrl'] ??
            data['photo'] ??
            data['profileImage'] ??
            data['image'] ??
            '')
        .toString()
        .trim();

    return UserProfile(
      uid: uid,
      docId: (docId != null && docId.isNotEmpty) ? docId : uid,
      fullName: rawName.isNotEmpty ? rawName : 'Peace Channel Member',
      email: rawEmail,
      phone: rawPhone,
      gender: rawGender.isNotEmpty ? rawGender : 'Male',
      isActive: data['isActive'] == true,
      role: rawRole,
      isCoordinatorFlag:
          data['isCoordinator'] is bool ? data['isCoordinator'] as bool : null,
      avatarUrl: rawDataset,
    );
  }

  /// Whether this user should see the 5-tab Coordinator shell.
  ///
  /// Explicitly checks `isCoordinator` / `role`, and treats legacy `isActive`
  /// documents without a `role` field as Coordinators for backward compatibility.
  bool get isCoordinator {
    if (isCoordinatorFlag != null) return isCoordinatorFlag!;
    final normalizedRole = role.toLowerCase();
    if (normalizedRole == 'coordinator' || normalizedRole == 'admin') {
      return true;
    }
    if (normalizedRole.isNotEmpty) {
      return false;
    }
    return isActive;
  }

  /// First name for personalized greetings (e.g. `Hey Anto`).
  String get firstName {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return 'Friend';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  /// Phone formatted with `+91-` prefix when a 10-digit number is stored.
  String get formattedPhone {
    final trimmed = phone.trim();
    if (trimmed.isEmpty) return '+91-Not set';
    if (trimmed.startsWith('+')) return trimmed;
    return '+91-$trimmed';
  }
}
