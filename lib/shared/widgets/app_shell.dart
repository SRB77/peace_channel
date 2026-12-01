import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/theme/app_theme.dart';
import 'package:peace_channel/features/home/views/home_page.dart';
import 'package:peace_channel/shared/widgets/peace_app_bar.dart';
import 'package:peace_channel/shared/widgets/peace_bottom_nav.dart';

/// Persistent application shell hosting [PeaceAppBar], tab views via
/// [IndexedStack], and [PeaceBottomNav].
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    this.homeTab,
    this.isCoordinator = true,
    this.onNotificationTap,
    this.onDonateTap,
  });

  /// Optional override for Tab 0 (`Home`). Defaults to [HomePage].
  final Widget? homeTab;

  /// Switches between 4-tab Member mode and 5-tab Coordinator mode.
  final bool isCoordinator;

  final VoidCallback? onNotificationTap;
  final VoidCallback? onDonateTap;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;

  void _showComingSoon(String label) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label will be available soon.')),
    );
  }

  void _handleCreateEventTap() {
    if (widget.isCoordinator) {
      setState(() => _currentIndex = 2);
    } else {
      _showComingSoon('Create Event');
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      widget.homeTab ?? HomePage(onCreateEventTap: _handleCreateEventTap),
      const _TabPlaceholder(
        title: 'UN SDG & Peace Channel',
        icon: Icons.public_outlined,
      ),
      if (widget.isCoordinator)
        const _TabPlaceholder(
          title: 'Create Event',
          icon: Icons.add_circle_outline,
        ),
      const _TabPlaceholder(
        title: 'Volunteer & Internships',
        icon: Icons.volunteer_activism_outlined,
      ),
      const _TabPlaceholder(
        title: 'Profile Hub',
        icon: Icons.person_outline,
      ),
    ];

    final safeIndex = _currentIndex.clamp(0, pages.length - 1);

    return Scaffold(
      appBar: PeaceAppBar(
        onNotificationTap:
            widget.onNotificationTap ?? () => _showComingSoon('Notifications'),
        onDonateTap: widget.onDonateTap ?? () => _showComingSoon('Donate'),
      ),
      body: IndexedStack(
        index: safeIndex,
        children: pages,
      ),
      bottomNavigationBar: PeaceBottomNav(
        currentIndex: safeIndex,
        isCoordinator: widget.isCoordinator,
        onTap: (index) => setState(() => _currentIndex = index),
      ),
    );
  }
}

class _TabPlaceholder extends StatelessWidget {
  const _TabPlaceholder({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: AppColors.primaryBlue),
          const SizedBox(height: 12),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    );
  }
}
