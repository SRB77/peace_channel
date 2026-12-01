import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/constants/app_assets.dart';
import 'package:peace_channel/core/theme/app_theme.dart';

/// Persistent top AppBar shared across all main shell tabs.
class PeaceAppBar extends StatelessWidget implements PreferredSizeWidget {
  const PeaceAppBar({
    super.key,
    this.onNotificationTap,
    this.onDonateTap,
  });

  final VoidCallback? onNotificationTap;
  final VoidCallback? onDonateTap;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.primaryBlue,
      toolbarHeight: 64,
      automaticallyImplyLeading: false,
      titleSpacing: 16,
      title: Image.asset(
        AppAssets.banner,
        height: 44,
        fit: BoxFit.contain,
        semanticLabel: 'PEACE CHANNEL',
        errorBuilder: (_, _, _) => const Text(
          'PEACE CHANNEL',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
      actions: [
        Center(
          child: SizedBox(
            width: 40,
            height: 40,
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                onTap: onNotificationTap,
                borderRadius: BorderRadius.circular(10),
                child: const Icon(
                  Icons.notifications_outlined,
                  color: AppColors.primaryBlue,
                  size: 22,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Center(
          child: Padding(
            padding: const EdgeInsets.only(right: 16),
            child: SizedBox(
              height: 40,
              child: OutlinedButton(
                onPressed: onDonateTap,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white, width: 1.4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  minimumSize: const Size(0, 40),
                  maximumSize: const Size(double.infinity, 40),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Donate',
                  style: TextStyle(
                    fontFamily: 'Lato',
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
