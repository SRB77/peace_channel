import 'package:peace_channel/core/constants/app_assets.dart';

/// Represents a United Nations Sustainable Development Goal aligned with
/// Peace Channel's mission.
class SdgGoal {
  const SdgGoal({
    required this.number,
    required this.title,
    required this.assetPath,
  });

  final int number;
  final String title;
  final String assetPath;

  /// The five UN SDGs displayed on the UN SDG & Peace Channel screen.
  static const List<SdgGoal> alignedGoals = <SdgGoal>[
    SdgGoal(
      number: 3,
      title: 'Good Health and Well-Being',
      assetPath: AppAssets.sdg03,
    ),
    SdgGoal(
      number: 4,
      title: 'Quality Education',
      assetPath: AppAssets.sdg04,
    ),
    SdgGoal(
      number: 10,
      title: 'Reduced Inequalities',
      assetPath: AppAssets.sdg10,
    ),
    SdgGoal(
      number: 13,
      title: 'Climate Action',
      assetPath: AppAssets.sdg13,
    ),
    SdgGoal(
      number: 16,
      title: 'Peace, Justice and Strong Institutions',
      assetPath: AppAssets.sdg16,
    ),
  ];
}
