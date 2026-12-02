import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/constants/app_assets.dart';
import 'package:peace_channel/core/theme/app_theme.dart';

/// Displays Peace Channel's mission statement, hero banner, and website link
/// matching `about.jpeg`.
class AboutPage extends StatelessWidget {
  const AboutPage({super.key, this.onOpenWebsiteTap});

  final VoidCallback? onOpenWebsiteTap;

  static const String _missionText =
      'PEACE CHANNEL is a secular youth peace movement aiming to transform '
      'individuals into peace lovers, peace makers and peace promoters. It '
      'seeks to replace cultures of violence with cultures of peace, '
      'transcending tribal, caste and class, regional and religious '
      'boundaries. It establishes Quality Peace Clubs, Peer Mediation Forums, '
      "Interfaith Dialogue and People's Forums for Peace to promote "
      'participatory learning of peace and human rights practices.';

  void _handleOpenWebsite(BuildContext context) {
    if (onOpenWebsiteTap != null) {
      onOpenWebsiteTap!();
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Opening https://peacechannel.in'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            height: 132,
            decoration: const BoxDecoration(color: AppColors.primaryBlue),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            alignment: Alignment.center,
            child: Image.asset(
              AppAssets.banner,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Peace Channel Movement',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            _missionText,
            textAlign: TextAlign.justify,
            style: TextStyle(
              fontFamily: 'Lato',
              fontSize: 15.5,
              height: 1.55,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton(
              onPressed: () => _handleOpenWebsite(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryBlue,
                side: const BorderSide(
                  color: AppColors.primaryBlue,
                  width: 1.2,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Open Website',
                    style: TextStyle(
                      fontFamily: 'Lato',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(
                    Icons.north_east,
                    size: 18,
                    color: AppColors.primaryBlue,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
