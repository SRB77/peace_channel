import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/constants/app_assets.dart';
import 'package:peace_channel/core/theme/app_theme.dart';
import 'package:peace_channel/features/sdg/models/sdg_goal_model.dart';

/// Static UN SDG & Peace Channel alignment screen matching `handHeart1.jpeg`
/// and `handHeart2.jpeg`.
class UnSdgPage extends StatelessWidget {
  const UnSdgPage({super.key});

  @override
  Widget build(BuildContext context) {
    final goals = SdgGoal.alignedGoals;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: Column(
        children: [
          const _UnPeaceHeroBanner(),
          const SizedBox(height: 20),
          const Text(
            'UN SDG & Peace Channel',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Our alignment to Sustainable\nDevelopment',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Lato',
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
              height: 1.25,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "Peace Channel Movement is aligned to several\nsub-goals of select UN SDG's",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Lato',
              fontSize: 14,
              fontWeight: FontWeight.w400,
              height: 1.35,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 22),
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 14.0;
              final tileWidth = (constraints.maxWidth - gap) / 2;

              return Column(
                children: [
                  Row(
                    children: [
                      _SdgTile(goal: goals[0], size: tileWidth),
                      const SizedBox(width: gap),
                      _SdgTile(goal: goals[1], size: tileWidth),
                    ],
                  ),
                  const SizedBox(height: gap),
                  Row(
                    children: [
                      _SdgTile(goal: goals[2], size: tileWidth),
                      const SizedBox(width: gap),
                      _SdgTile(goal: goals[3], size: tileWidth),
                    ],
                  ),
                  const SizedBox(height: gap),
                  Center(
                    child: _SdgTile(goal: goals[4], size: tileWidth),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _UnPeaceHeroBanner extends StatelessWidget {
  const _UnPeaceHeroBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.primaryBlue,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            AppAssets.categoryUn,
            height: 84,
            fit: BoxFit.contain,
            semanticLabel: 'United Nations',
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Image.asset(
              AppAssets.banner,
              height: 74,
              fit: BoxFit.contain,
              semanticLabel: 'Peace Channel',
            ),
          ),
        ],
      ),
    );
  }
}

class _SdgTile extends StatelessWidget {
  const _SdgTile({
    required this.goal,
    required this.size,
  });

  final SdgGoal goal;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        goal.assetPath,
        fit: BoxFit.cover,
        semanticLabel: 'SDG ${goal.number}: ${goal.title}',
      ),
    );
  }
}
