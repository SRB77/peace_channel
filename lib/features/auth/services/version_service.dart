import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:peace_channel/core/services/firebase_service.dart';

/// Result of checking Firestore `version/android_user`.
class AppVersionStatus {
  const AppVersionStatus({
    required this.updateAvailable,
    this.latestVersionLabel = '',
    this.storeUrl = '',
    this.isHighPriority = false,
  });

  final bool updateAvailable;
  final String latestVersionLabel;
  final String storeUrl;
  final bool isHighPriority;
}

/// Checks `version/android_user` in Firestore while defensively rejecting
/// misconfigured legacy store URLs (e.g. `nbse.nagaland.connect`).
class VersionService {
  VersionService({this.firestore});

  static const int currentVersionCode = 4;
  static const String expectedAndroidPackage = 'org.peacechannel.peace_channel';

  final FirebaseFirestore? firestore;

  FirebaseFirestore get _db => firestore ?? FirebaseFirestore.instance;

  Future<AppVersionStatus> checkForUpdate() async {
    if (!FirebaseService.isInitialized) {
      return const AppVersionStatus(updateAvailable: false);
    }

    try {
      final doc = await _db.collection('version').doc('android_user').get();
      final data = doc.data();
      if (data == null) {
        return const AppVersionStatus(updateAvailable: false);
      }

      final remoteCode = data['versionCode'] is int
          ? data['versionCode'] as int
          : int.tryParse('${data['versionCode'] ?? ''}') ?? 0;

      if (remoteCode <= currentVersionCode) {
        return const AppVersionStatus(updateAvailable: false);
      }

      final rawUrl = (data['url'] ?? '').toString().trim();
      final safeUrl = rawUrl.contains(expectedAndroidPackage) ||
              rawUrl.contains('peace.channel.nagaland')
          ? rawUrl
          : 'https://play.google.com/store/apps/details?id=$expectedAndroidPackage';

      final priority = (data['priority'] ?? '').toString().toUpperCase();
      return AppVersionStatus(
        updateAvailable: true,
        latestVersionLabel: (data['versionID'] ?? '').toString().trim(),
        storeUrl: safeUrl,
        isHighPriority: priority == 'HIGH',
      );
    } catch (_) {
      return const AppVersionStatus(updateAvailable: false);
    }
  }
}
