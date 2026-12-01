import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/constants/app_assets.dart';
import 'package:peace_channel/core/theme/app_theme.dart';

class _NavTabSpec {
  const _NavTabSpec({
    required this.label,
    required this.iconAsset,
    required this.activeIconAsset,
    required this.fallbackIcon,
  });

  final String label;
  final String iconAsset;
  final String activeIconAsset;
  final IconData fallbackIcon;
}

/// Persistent role-aware bottom navigation bar.
///
/// Supports 4-tab Member mode (`Home`, `UN SDG`, `Volunteer`, `Profile`) and
/// 5-tab Coordinator mode (inserting `Create` at index 2).
class PeaceBottomNav extends StatelessWidget {
  const PeaceBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.isCoordinator = false,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final bool isCoordinator;

  static const _memberTabs = <_NavTabSpec>[
    _NavTabSpec(
      label: 'Home',
      iconAsset: AppAssets.navHome,
      activeIconAsset: AppAssets.navHomeWhite,
      fallbackIcon: Icons.home_outlined,
    ),
    _NavTabSpec(
      label: 'UN SDG',
      iconAsset: AppAssets.navCare,
      activeIconAsset: AppAssets.navCareWhite,
      fallbackIcon: Icons.public_outlined,
    ),
    _NavTabSpec(
      label: 'Volunteer',
      iconAsset: AppAssets.navDocument,
      activeIconAsset: AppAssets.navDocumentWhite,
      fallbackIcon: Icons.volunteer_activism_outlined,
    ),
    _NavTabSpec(
      label: 'Profile',
      iconAsset: AppAssets.navUser,
      activeIconAsset: AppAssets.navUserWhite,
      fallbackIcon: Icons.person_outline,
    ),
  ];

  static final _coordinatorTabs = <_NavTabSpec>[
    _memberTabs[0],
    _memberTabs[1],
    const _NavTabSpec(
      label: 'Create',
      iconAsset: AppAssets.navCreate,
      activeIconAsset: AppAssets.navCreateWhite,
      fallbackIcon: Icons.add_circle_outline,
    ),
    _memberTabs[2],
    _memberTabs[3],
  ];

  @override
  Widget build(BuildContext context) {
    final tabs = isCoordinator ? _coordinatorTabs : _memberTabs;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.lightTint,
        border: Border(
          top: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: List.generate(tabs.length, (index) {
              final tab = tabs[index];
              final isSelected = index == currentIndex;

              return Expanded(
                child: Semantics(
                  label: tab.label,
                  selected: isSelected,
                  button: true,
                  child: InkWell(
                    onTap: () => onTap(index),
                    child: Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected
                              ? AppColors.primaryBlue
                              : Colors.transparent,
                        ),
                        alignment: Alignment.center,
                        child: Image.asset(
                          isSelected ? tab.activeIconAsset : tab.iconAsset,
                          width: isSelected ? 26 : 28,
                          height: isSelected ? 26 : 28,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => Icon(
                            tab.fallbackIcon,
                            size: 28,
                            color: isSelected
                                ? Colors.white
                                : AppColors.primaryBlue,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
