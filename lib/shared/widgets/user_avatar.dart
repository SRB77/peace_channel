import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/theme/app_theme.dart';

/// Shared circular user avatar supporting network images, loading state,
/// diagnostic error logging, and a clean initial/icon fallback.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.size,
    this.avatarUrl,
    this.fallbackInitial,
    this.borderWidth = 2.5,
  });

  final double size;
  final String? avatarUrl;
  final String? fallbackInitial;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final trimmedUrl = avatarUrl?.trim() ?? '';
    final hasNetworkAvatar = trimmedUrl.isNotEmpty;

    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(borderWidth),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.primaryBlue,
          width: borderWidth,
        ),
      ),
      child: ClipOval(
        child: hasNetworkAvatar
            ? Image.network(
                trimmedUrl,
                width: size,
                height: size,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Container(
                    color: AppColors.lightTint,
                    alignment: Alignment.center,
                    child: SizedBox(
                      width: size * 0.28,
                      height: size * 0.28,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  debugPrint('UserAvatar load failed ($trimmedUrl): $error');
                  return _fallback();
                },
              )
            : _fallback(),
      ),
    );
  }

  Widget _fallback() {
    final initial = fallbackInitial?.trim() ?? '';
    if (initial.isNotEmpty) {
      return Container(
        color: AppColors.lightTint,
        alignment: Alignment.center,
        child: Text(
          initial[0].toUpperCase(),
          style: TextStyle(
            fontFamily: 'Lato',
            fontSize: size * 0.42,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryBlue,
          ),
        ),
      );
    }

    return Container(
      color: AppColors.lightTint,
      alignment: Alignment.center,
      child: Icon(
        Icons.person,
        size: size * 0.52,
        color: AppColors.primaryBlue,
      ),
    );
  }
}
