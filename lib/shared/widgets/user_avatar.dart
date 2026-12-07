import 'package:cached_network_image/cached_network_image.dart';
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
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.primaryBlue,
          width: borderWidth,
        ),
      ),
      child: ClipOval(
        child: hasNetworkAvatar
            ? CachedNetworkImage(
                imageUrl: trimmedUrl,
                memCacheWidth: (size * 3).round(),
                width: size,
                height: size,
                fit: BoxFit.cover,
                fadeInDuration: const Duration(milliseconds: 150),
                placeholder: (_, _) => Container(color: AppColors.lightTint),
                errorWidget: (_, url, error) {
                  debugPrint('UserAvatar load failed ($url): $error');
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
