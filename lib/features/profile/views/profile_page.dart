import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/theme/app_theme.dart';

/// Profile hub screen displaying the user's summary card and navigation menu.
class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    this.name = 'Chandan',
    this.email = 'sarumanoj86@gmail.com',
    this.phone = '+91-9692731485',
    this.avatarUrl,
    this.onEditProfileTap,
    this.onPartnersTap,
    this.onAboutTap,
    this.onHelpdeskTap,
    this.onShareTap,
    this.onLogoutTap,
  });

  final String name;
  final String email;
  final String phone;
  final String? avatarUrl;

  final VoidCallback? onEditProfileTap;
  final VoidCallback? onPartnersTap;
  final VoidCallback? onAboutTap;
  final VoidCallback? onHelpdeskTap;
  final VoidCallback? onShareTap;
  final VoidCallback? onLogoutTap;

  @override
  Widget build(BuildContext context) {
    final menuItems = <_ProfileMenuItemData>[
      _ProfileMenuItemData(
        icon: Icons.person_outline_rounded,
        label: 'Edit Profile',
        onTap: onEditProfileTap,
      ),
      _ProfileMenuItemData(
        icon: Icons.handshake_outlined,
        label: 'Our Partners',
        onTap: onPartnersTap,
      ),
      _ProfileMenuItemData(
        customIcon: const Text(
          'i',
          style: TextStyle(
            fontFamily: 'serif',
            fontStyle: FontStyle.italic,
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryBlue,
            height: 1,
          ),
        ),
        label: 'About Peace Channel',
        onTap: onAboutTap,
      ),
      _ProfileMenuItemData(
        icon: Icons.sms_outlined,
        label: 'Helpdesk / Support',
        onTap: onHelpdeskTap,
      ),
      _ProfileMenuItemData(
        icon: Icons.share_outlined,
        label: 'Share the app',
        onTap: onShareTap,
      ),
      _ProfileMenuItemData(
        icon: Icons.logout_rounded,
        label: 'Logout',
        onTap: onLogoutTap,
      ),
    ];

    return ColoredBox(
      color: AppColors.surface,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Column(
          children: [
            _ProfileSummaryCard(
              name: name,
              email: email,
              phone: phone,
              avatarUrl: avatarUrl,
            ),
            const SizedBox(height: 16),
            _ProfileMenuCard(items: menuItems),
          ],
        ),
      ),
    );
  }
}

class _ProfileSummaryCard extends StatelessWidget {
  const _ProfileSummaryCard({
    required this.name,
    required this.email,
    required this.phone,
    this.avatarUrl,
  });

  final String name;
  final String email;
  final String phone;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFECEFF3)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x16000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          _ProfileAvatar(avatarUrl: avatarUrl, size: 94),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Lato',
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Lato',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF3FB),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.primaryBlue,
                      width: 1.1,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    phone,
                    style: const TextStyle(
                      fontFamily: 'Lato',
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileMenuCard extends StatelessWidget {
  const _ProfileMenuCard({required this.items});

  final List<_ProfileMenuItemData> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFECEFF3)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x16000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Column(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              _ProfileMenuRow(item: items[i]),
              if (i < items.length - 1)
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: Color(0xFFE5E7EB),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProfileMenuRow extends StatelessWidget {
  const _ProfileMenuRow({required this.item});

  final _ProfileMenuItemData item;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      child: InkWell(
        onTap: item.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF3FB),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: item.customIcon ??
                    Icon(
                      item.icon,
                      color: AppColors.primaryBlue,
                      size: 22,
                    ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Text(
                  item.label,
                  style: const TextStyle(
                    fontFamily: 'Lato',
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.primaryBlue,
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({
    required this.size,
    this.avatarUrl,
  });

  final String? avatarUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final hasNetworkAvatar = avatarUrl != null && avatarUrl!.trim().isNotEmpty;

    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.primaryBlue,
          width: 2.5,
        ),
      ),
      child: ClipOval(
        child: hasNetworkAvatar
            ? Image.network(
                avatarUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _fallbackAvatar(),
              )
            : _fallbackAvatar(),
      ),
    );
  }

  Widget _fallbackAvatar() {
    return Container(
      color: AppColors.lightTint,
      alignment: Alignment.center,
      child: const Icon(
        Icons.person,
        size: 48,
        color: AppColors.primaryBlue,
      ),
    );
  }
}

class _ProfileMenuItemData {
  const _ProfileMenuItemData({
    this.icon,
    this.customIcon,
    required this.label,
    this.onTap,
  });

  final IconData? icon;
  final Widget? customIcon;
  final String label;
  final VoidCallback? onTap;
}
