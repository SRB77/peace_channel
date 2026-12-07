import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/services/external_link_service.dart';
import 'package:peace_channel/core/theme/app_theme.dart';
import 'package:peace_channel/features/about/views/about_page.dart';
import 'package:peace_channel/features/auth/models/user_profile.dart';
import 'package:peace_channel/features/events/models/event_category.dart';
import 'package:peace_channel/features/events/services/event_draft_service.dart';
import 'package:peace_channel/features/events/views/create_event_form_page.dart';
import 'package:peace_channel/features/events/views/create_event_page.dart';
import 'package:peace_channel/features/helpdesk/services/helpdesk_repository.dart';
import 'package:peace_channel/features/helpdesk/views/helpdesk_page.dart';
import 'package:peace_channel/features/home/controllers/home_controller.dart';
import 'package:peace_channel/features/home/views/home_page.dart';
import 'package:peace_channel/features/internships/views/volunteer_page.dart';
import 'package:peace_channel/features/notifications/views/circulars_page.dart';
import 'package:peace_channel/features/partners/services/partners_repository.dart';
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
    this.userProfile,
    this.isCoordinator = true,
    this.onNotificationTap,
    this.onDonateTap,
    this.onLogoutTap,
    this.onUpdateProfile,
    this.partnersRepository,
    this.helpdeskRepository,
    this.initialEventRecovery,
    this.notificationCount = 0,
  });

  /// Optional override for Tab 0 (`Home`). Defaults to [HomePage].
  final Widget? homeTab;

  /// Authenticated user profile used to populate Profile, Helpdesk, and
  /// Create Event greetings.
  final UserProfile? userProfile;

  /// Switches between 4-tab Member mode and 5-tab Coordinator mode.
  final bool isCoordinator;

  final VoidCallback? onNotificationTap;
  final VoidCallback? onDonateTap;
  final VoidCallback? onLogoutTap;
  final FutureOr<bool> Function(String name, String phone, String gender)?
      onUpdateProfile;
  final PartnersRepository? partnersRepository;
  final HelpdeskRepository? helpdeskRepository;
  final EventDraftRecovery? initialEventRecovery;
  final int notificationCount;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final GlobalKey<NavigatorState> _homeNavigatorKey =
      GlobalKey<NavigatorState>();
  final GlobalKey<NavigatorState> _profileNavigatorKey =
      GlobalKey<NavigatorState>();
  final GlobalKey<NavigatorState> _createEventNavigatorKey =
      GlobalKey<NavigatorState>();
  late final ValueNotifier<UserProfile?> _profileNotifier;
  HomeController? _homeController;
  int _currentIndex = 0;
  DateTime? _lastBackPressAt;
  bool _consumedInitialRecovery = false;

  @override
  void initState() {
    super.initState();
    _profileNotifier = ValueNotifier<UserProfile?>(widget.userProfile);
    if (widget.homeTab == null) {
      _homeController = HomeController();
    }
    final recovery = widget.initialEventRecovery;
    if (recovery != null && widget.isCoordinator) {
      _currentIndex = 2;
      _consumedInitialRecovery = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _pushRecoveredEventForm(recovery);
      });
    }
  }

  @override
  void didUpdateWidget(covariant AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.homeTab == null && _homeController == null) {
      _homeController = HomeController();
    } else if (widget.homeTab != null && _homeController != null) {
      _homeController?.dispose();
      _homeController = null;
    }
    if (widget.userProfile != oldWidget.userProfile) {
      _profileNotifier.value = widget.userProfile;
    }
    final recovery = widget.initialEventRecovery;
    if (!_consumedInitialRecovery &&
        recovery != null &&
        recovery != oldWidget.initialEventRecovery &&
        widget.isCoordinator) {
      _consumedInitialRecovery = true;
      setState(() => _currentIndex = 2);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _pushRecoveredEventForm(recovery);
      });
    }
  }

  void _pushRecoveredEventForm(EventDraftRecovery recovery) {
    final matchedCategory = EventCategory.all.firstWhere(
      (c) => c.id == recovery.draft.categoryId,
      orElse: () => EventCategory.all.first,
    );
    final initialImage = recovery.imageBytes != null
        ? PickedEventImage(
            bytes: recovery.imageBytes!,
            extension: recovery.imageExtension,
          )
        : null;
    _createEventNavigatorKey.currentState?.push(
      MaterialPageRoute<void>(
        builder: (_) => CreateEventFormPage(
          category: matchedCategory,
          initialDraft: recovery.draft,
          initialImage: initialImage,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _homeController?.dispose();
    _homeController = null;
    _profileNotifier.dispose();
    super.dispose();
  }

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

  void _handleEventCreated() {
    _homeController?.loadEvents();
    if (mounted && _currentIndex != 0) {
      setState(() => _currentIndex = 0);
    }
  }

  void _openNotifications() {
    if (_currentIndex != 0) {
      setState(() => _currentIndex = 0);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final nav = _homeNavigatorKey.currentState;
      if (nav == null) return;
      if (!nav.canPop()) {
        nav.push(
          MaterialPageRoute<void>(
            builder: (_) => const CircularsPage(),
          ),
        );
      }
    });
  }

  void _handleTabTap(int index) {
    if (index == 0 && _currentIndex == 0) {
      _homeNavigatorKey.currentState?.popUntil((route) => route.isFirst);
      return;
    }
    if (widget.isCoordinator && index == 2 && _currentIndex == 2) {
      _createEventNavigatorKey.currentState
          ?.popUntil((route) => route.isFirst);
      return;
    }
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
          builder: (navContext) => ValueListenableBuilder<UserProfile?>(
            valueListenable: _profileNotifier,
            builder: (context, profile, _) {
              final displayName = profile?.fullName ?? 'Chandan';
              final displayEmail = profile?.email ?? 'sarumanoj86@gmail.com';
              final displayPhone = profile?.formattedPhone ?? '+91-9692731485';
              final rawPhone = profile?.phone ?? '9692731485';
              final gender = profile?.gender ?? 'Male';
              final avatarUrl =
                  (profile != null && profile.avatarUrl.isNotEmpty)
                      ? profile.avatarUrl
                      : null;

              return ProfilePage(
                name: displayName,
                email: displayEmail,
                phone: displayPhone,
                avatarUrl: avatarUrl,
                onEditProfileTap: () => _pushProfileSubpage(
                  navContext,
                  EditProfilePage(
                    showAppBar: false,
                    initialName: displayName,
                    initialPhone: rawPhone,
                    initialGender: gender,
                    avatarUrl: avatarUrl,
                    onSave: widget.onUpdateProfile,
                  ),
                ),
                onPartnersTap: () => _pushProfileSubpage(
                  navContext,
                  OurPartnersPage(repository: widget.partnersRepository),
                ),
                onAboutTap: () => _pushProfileSubpage(
                  navContext,
                  const AboutPage(),
                ),
                onHelpdeskTap: () => _pushProfileSubpage(
                  navContext,
                  HelpdeskPage(
                    initialName: displayName,
                    initialPhone: displayPhone,
                    initialEmail: displayEmail,
                    repository: widget.helpdeskRepository,
                  ),
                ),
                onShareTap: () => ExternalLinkService.shareApp(context),
                onLogoutTap:
                    widget.onLogoutTap ?? () => _showComingSoon('Logout'),
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.userProfile;
    final pages = <Widget>[
      Navigator(
        key: _homeNavigatorKey,
        onGenerateRoute: (settings) => MaterialPageRoute<void>(
          settings: settings,
          builder: (_) =>
              widget.homeTab ??
              HomePage(
                controller: _homeController,
                onCreateEventTap: _handleCreateEventTap,
              ),
        ),
      ),
      const UnSdgPage(),
      if (widget.isCoordinator)
        Navigator(
          key: _createEventNavigatorKey,
          onGenerateRoute: (settings) => MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => CreateEventPage(
              userName: profile?.firstName ?? 'Anto',
              avatarUrl: (profile != null && profile.avatarUrl.isNotEmpty)
                  ? profile.avatarUrl
                  : null,
              onEventCreated: _handleEventCreated,
            ),
          ),
        ),
      const VolunteerPage(),
      _buildProfileTab(),
    ];

    final safeIndex = _currentIndex.clamp(0, pages.length - 1);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_currentIndex == 0 &&
            (_homeNavigatorKey.currentState?.canPop() ?? false)) {
          _homeNavigatorKey.currentState!.pop();
          return;
        }
        if (widget.isCoordinator &&
            _currentIndex == 2 &&
            (_createEventNavigatorKey.currentState?.canPop() ?? false)) {
          _createEventNavigatorKey.currentState!.pop();
          return;
        }
        if (_currentIndex == _profileTabIndex &&
            (_profileNavigatorKey.currentState?.canPop() ?? false)) {
          _profileNavigatorKey.currentState!.pop();
          return;
        }
        if (_currentIndex != 0) {
          setState(() => _currentIndex = 0);
          return;
        }
        final now = DateTime.now();
        if (_lastBackPressAt != null &&
            now.difference(_lastBackPressAt!) < const Duration(seconds: 2)) {
          SystemNavigator.pop();
          return;
        }
        _lastBackPressAt = now;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Press back again to exit'),
              duration: Duration(seconds: 2),
            ),
          );
      },
      child: Scaffold(
        appBar: PeaceAppBar(
          notificationCount: widget.notificationCount,
          onNotificationTap: widget.onNotificationTap ?? _openNotifications,
          onDonateTap: widget.onDonateTap ??
              () => ExternalLinkService.openWebsite(context),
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
      ),
    );
  }
}
