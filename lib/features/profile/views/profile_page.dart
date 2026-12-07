import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/theme/app_theme.dart';
import 'package:peace_channel/shared/widgets/user_avatar.dart';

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
        hugeIcon: HugeIcons.strokeRoundedUser,
        label: 'Edit Profile',
        onTap: onEditProfileTap,
      ),
      _ProfileMenuItemData(
        hugeIcon: HugeIcons.strokeRoundedAgreement02,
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
        hugeIcon: HugeIcons.strokeRoundedMessage01,
        label: 'Helpdesk / Support',
        onTap: onHelpdeskTap,
      ),
      _ProfileMenuItemData(
        hugeIcon: HugeIcons.strokeRoundedShare08,
        label: 'Share the app',
        onTap: onShareTap,
      ),
      _ProfileMenuItemData(
        hugeIcon: HugeIcons.strokeRoundedLogout01,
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
        border: Border.all(color: const Color(0xFFEDF2F7), width: 0.8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          UserAvatar(avatarUrl: avatarUrl, size: 96),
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
                    fontFamily: 'Poppins',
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
        border: Border.all(color: const Color(0xFFEDF2F7), width: 0.8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 6,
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
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFE7F0FD),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: item.customIcon ??
                    HugeIcon(
                      icon: item.hugeIcon!,
                      color: AppColors.primaryBlue,
                      size: 22,
                      strokeWidth: 1.7,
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
              HugeIcon(
                icon: HugeIcons.strokeRoundedArrowRight01,
                color: AppColors.primaryBlue,
                size: 22,
                strokeWidth: 1.8,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileMenuItemData {
  const _ProfileMenuItemData({
    this.hugeIcon,
    this.customIcon,
    required this.label,
    this.onTap,
  });

  final List<List<dynamic>>? hugeIcon;
  final Widget? customIcon;
  final String label;
  final VoidCallback? onTap;
}
