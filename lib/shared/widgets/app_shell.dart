import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/theme/app_theme.dart';
import 'package:peace_channel/features/about/views/about_page.dart';
import 'package:peace_channel/features/events/views/create_event_page.dart';
import 'package:peace_channel/features/helpdesk/views/helpdesk_page.dart';
import 'package:peace_channel/features/home/views/home_page.dart';
import 'package:peace_channel/features/internships/views/volunteer_page.dart';
import 'package:peace_channel/features/partners/views/our_partners_page.dart';
import 'package:peace_channel/features/profile/views/edit_profile_page.dart';
import 'package:peace_channel/features/profile/views/profile_page.dart';
import 'package:peace_channel/features/sdg/views/un_sdg_page.dart';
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
  final GlobalKey<NavigatorState> _profileNavigatorKey =
      GlobalKey<NavigatorState>();
  int _currentIndex = 0;

  int get _profileTabIndex => widget.isCoordinator ? 4 : 3;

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

  void _handleTabTap(int index) {
    if (index == _profileTabIndex && _currentIndex == _profileTabIndex) {
      _profileNavigatorKey.currentState?.popUntil((route) => route.isFirst);
      return;
    }
    setState(() => _currentIndex = index);
  }

  void _pushProfileSubpage(BuildContext navContext, Widget page) {
    Navigator.of(navContext).push(
      MaterialPageRoute<void>(
        builder: (_) => Material(
          color: AppColors.surface,
          child: page,
        ),
      ),
    );
  }

  Widget _buildProfileTab() {
    return Navigator(
      key: _profileNavigatorKey,
      onGenerateRoute: (settings) {
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (navContext) => ProfilePage(
            onEditProfileTap: () => _pushProfileSubpage(
              navContext,
              const EditProfilePage(showAppBar: false),
            ),
            onPartnersTap: () => _pushProfileSubpage(
              navContext,
              const OurPartnersPage(),
            ),
            onAboutTap: () => _pushProfileSubpage(
              navContext,
              const AboutPage(),
            ),
            onHelpdeskTap: () => _pushProfileSubpage(
              navContext,
              const HelpdeskPage(),
            ),
            onShareTap: () => _showComingSoon('Share the app'),
            onLogoutTap: () => _showComingSoon('Logout'),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      widget.homeTab ?? HomePage(onCreateEventTap: _handleCreateEventTap),
      const UnSdgPage(),
      if (widget.isCoordinator) const CreateEventPage(),
      const VolunteerPage(),
      _buildProfileTab(),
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
        onTap: _handleTabTap,
      ),
    );
  }
}
