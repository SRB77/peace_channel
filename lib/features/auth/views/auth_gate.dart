import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/services/external_link_service.dart';
import 'package:peace_channel/core/theme/app_theme.dart';
import 'package:peace_channel/features/auth/controllers/auth_controller.dart';
import 'package:peace_channel/features/auth/services/auth_repository.dart';
import 'package:peace_channel/features/auth/services/version_service.dart';
import 'package:peace_channel/features/auth/views/login_page.dart';
import 'package:peace_channel/features/auth/views/onboarding_page.dart';
import 'package:peace_channel/features/auth/views/register_page.dart';
import 'package:peace_channel/shared/widgets/app_shell.dart';
import 'package:peace_channel/shared/widgets/state_views.dart';

enum _UnauthenticatedStage {
  onboarding,
  login,
  register,
}

/// Top-level gate coordinating Version Check, Onboarding, Login/Register, and
/// the authenticated [AppShell].
class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    this.authController,
    this.authRepository,
    this.versionService,
    this.skipOnboarding = false,
  });

  final AuthController? authController;
  final AuthRepository? authRepository;
  final VersionService? versionService;
  final bool skipOnboarding;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final AuthController _controller;
  late final bool _ownsController;
  late final VersionService _versionService;
  late _UnauthenticatedStage _stage;
  bool _versionChecked = false;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.authController == null;
    _controller = widget.authController ??
        AuthController(repository: widget.authRepository);
    _versionService = widget.versionService ?? VersionService();
    _stage = widget.skipOnboarding
        ? _UnauthenticatedStage.login
        : _UnauthenticatedStage.onboarding;
    _controller.addListener(_onAuthChanged);
    unawaited(_checkVersion());
  }

  @override
  void dispose() {
    _controller.removeListener(_onAuthChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _onAuthChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _checkVersion() async {
    if (_versionChecked) return;
    _versionChecked = true;
    final status = await _versionService.checkForUpdate();
    if (!mounted || !status.updateAvailable) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: !status.isHighPriority,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Update Available'),
        content: Text(
          status.latestVersionLabel.isNotEmpty
              ? 'A newer version (${status.latestVersionLabel}) of Peace Channel is available.'
              : 'A newer version of Peace Channel is available.',
        ),
        actions: [
          if (!status.isHighPriority)
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Later'),
            ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              if (status.storeUrl.isNotEmpty) {
                ExternalLinkService.openUrl(context, status.storeUrl);
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (shouldLogout != true || !mounted) return;
    setState(() => _stage = _UnauthenticatedStage.login);
    await _controller.signOut();
  }

  @override
  Widget build(BuildContext context) {
    switch (_controller.status) {
      case AuthStatus.initializing:
        return const Scaffold(
          backgroundColor: AppColors.surface,
          body: LoadingView(message: 'Starting Peace Channel...'),
        );
      case AuthStatus.unauthenticated:
        switch (_stage) {
          case _UnauthenticatedStage.onboarding:
            return OnboardingPage(
              onFinished: () =>
                  setState(() => _stage = _UnauthenticatedStage.login),
            );
          case _UnauthenticatedStage.login:
            return LoginPage(
              controller: _controller,
              onRegisterTap: () =>
                  setState(() => _stage = _UnauthenticatedStage.register),
            );
          case _UnauthenticatedStage.register:
            return RegisterPage(
              controller: _controller,
              onBackToLogin: () =>
                  setState(() => _stage = _UnauthenticatedStage.login),
            );
        }
      case AuthStatus.authenticated:
        final profile = _controller.profile;
        return AppShell(
          userProfile: profile,
          isCoordinator: profile?.isCoordinator ?? true,
          onLogoutTap: _confirmLogout,
          onUpdateProfile: (name, phone, gender) => _controller.updateProfile(
            fullName: name,
            phone: phone,
            gender: gender,
          ),
        );
    }
  }
}
