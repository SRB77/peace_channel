import 'package:peace_channel/core/constants/app_assets.dart';

/// Represents a selectable Peace Channel event category on the Create Event grid.
class EventCategory {
  const EventCategory({
    required this.id,
    required this.title,
    required this.assetPath,
  });

  /// Stable identifier for routing and analytics.
  final String id;

  /// Display label shown beneath the category icon.
  final String title;

  /// Local asset path from [AppAssets].
  final String assetPath;

  /// Category IDs that use the standard event creation form backed by the
  /// Firestore `events` collection.
  static const Set<String> standardFormIds = <String>{
    'peace_club',
    'inter_faith_meet',
    'peer_mediation',
    'peace_retreat',
    'peace_knit',
    'women_peace_builders',
    'teachers_for_peace',
    'peace_villages',
  };

  /// Whether selecting this category opens the standard event creation form.
  bool get usesStandardEventForm => standardFormIds.contains(id);

  /// All 11 Peace Channel event categories in grid display order.
  static const List<EventCategory> all = [
    EventCategory(
      id: 'peace_club',
      title: 'Peace Club',
      assetPath: AppAssets.categoryPartners,
    ),
    EventCategory(
      id: 'inter_faith_meet',
      title: 'Inter Faith Meet',
      assetPath: AppAssets.categoryReligion,
    ),
    EventCategory(
      id: 'peer_mediation',
      title: 'Peer Mediation',
      assetPath: AppAssets.categoryTeamwork,
    ),
    EventCategory(
      id: 'peace_retreat',
      title: 'Peace Retreat',
      assetPath: AppAssets.categoryMeditation,
    ),
    EventCategory(
      id: 'peace_knit',
      title: 'Peace Knit',
      assetPath: AppAssets.categoryBird,
    ),
    EventCategory(
      id: 'women_peace_builders',
      title: 'Women Peace Builders',
      assetPath: AppAssets.categoryWomen,
    ),
    EventCategory(
      id: 'teachers_for_peace',
      title: 'Teachers For Peace',
      assetPath: AppAssets.categoryTraining,
    ),
    EventCategory(
      id: 'peace_education',
      title: 'Peace Education',
      assetPath: AppAssets.categoryBooks,
    ),
    EventCategory(
      id: 'peace_villages',
      title: 'Peace Villages',
      assetPath: AppAssets.categoryVillage,
    ),
    EventCategory(
      id: 'research_publications',
      title: 'Research & Publications',
      assetPath: AppAssets.categoryResearch,
    ),
    EventCategory(
      id: 'success_story',
      title: 'Success Story',
      assetPath: AppAssets.categoryReview,
    ),
  ];
}
