import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

/// Serializable draft of an in-progress event form, saved before launching
/// the platform camera/gallery picker so Android process-death recovery can
/// restore the user's entries.
class EventDraft {
  const EventDraft({
    required this.categoryId,
    required this.eventType,
    required this.eventName,
    required this.description,
    this.startingDate,
    this.endingDate,
    required this.stateName,
    this.district,
    required this.place,
    required this.male,
    required this.female,
  });

  final String categoryId;
  final String eventType;
  final String eventName;
  final String description;
  final DateTime? startingDate;
  final DateTime? endingDate;
  final String stateName;
  final String? district;
  final String place;
  final String male;
  final String female;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'categoryId': categoryId,
        'eventType': eventType,
        'eventName': eventName,
        'description': description,
        'startingDate': startingDate?.toIso8601String(),
        'endingDate': endingDate?.toIso8601String(),
        'stateName': stateName,
        'district': district,
        'place': place,
        'male': male,
        'female': female,
      };

  factory EventDraft.fromJson(Map<String, dynamic> json) {
    final startRaw = json['startingDate'];
    final endRaw = json['endingDate'];
    return EventDraft(
      categoryId: (json['categoryId'] as String?) ?? '',
      eventType: (json['eventType'] as String?) ?? '',
      eventName: (json['eventName'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      startingDate: startRaw is String ? DateTime.tryParse(startRaw) : null,
      endingDate: endRaw is String ? DateTime.tryParse(endRaw) : null,
      stateName: (json['stateName'] as String?) ?? '',
      district: json['district'] as String?,
      place: (json['place'] as String?) ?? '',
      male: (json['male'] as String?) ?? '0',
      female: (json['female'] as String?) ?? '0',
    );
  }
}

/// Recovered event draft paired with the image captured before Android killed
/// the activity.
class EventDraftRecovery {
  const EventDraftRecovery({
    required this.draft,
    required this.imageBytes,
    required this.imageExtension,
  });

  final EventDraft draft;
  final Uint8List? imageBytes;
  final String imageExtension;
}

/// Persists and recovers temporary event form drafts across Android camera
/// activity recreation.
abstract final class EventDraftService {
  static const String _draftFileName = 'peace_channel_event_draft.json';

  static File _draftFile() =>
      File('${Directory.systemTemp.path}/$_draftFileName');

  static Future<void> saveDraft(EventDraft draft) async {
    if (kIsWeb) return;
    try {
      await _draftFile().writeAsString(jsonEncode(draft.toJson()));
    } catch (_) {
      // Best-effort persistence; never block image picking.
    }
  }

  static Future<EventDraft?> loadDraft() async {
    if (kIsWeb) return null;
    try {
      final file = _draftFile();
      if (!await file.exists()) return null;
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return EventDraft.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearDraft() async {
    if (kIsWeb) return;
    try {
      final file = _draftFile();
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore cleanup errors.
    }
  }

  static Future<EventDraftRecovery?> recoverLostCameraDraft() async {
    if (kIsWeb || !Platform.isAndroid) return null;
    try {
      final draft = await loadDraft();
      if (draft == null) return null;

      LostDataResponse? response;
      try {
        response = await ImagePicker().retrieveLostData();
      } catch (_) {
        await clearDraft();
        return null;
      }

      final file = response.file;
      if (file == null) {
        await clearDraft();
        return null;
      }

      final bytes = await file.readAsBytes();
      final dotIndex = file.name.lastIndexOf('.');
      final ext = dotIndex >= 0 ? file.name.substring(dotIndex + 1) : 'jpg';
      return EventDraftRecovery(
        draft: draft,
        imageBytes: bytes,
        imageExtension: ext.isEmpty ? 'jpg' : ext,
      );
    } catch (_) {
      return null;
    }
  }
}
