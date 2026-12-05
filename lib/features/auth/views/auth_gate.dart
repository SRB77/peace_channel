import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/services/external_link_service.dart';
import 'package:peace_channel/core/services/firebase_service.dart';
import 'package:peace_channel/core/theme/app_theme.dart';
import 'package:peace_channel/features/auth/controllers/auth_controller.dart';
import 'package:peace_channel/features/auth/services/auth_repository.dart';
import 'package:peace_channel/features/auth/services/version_service.dart';
import 'package:peace_channel/features/auth/views/login_page.dart';
import 'package:peace_channel/features/auth/views/onboarding_page.dart';
import 'package:peace_channel/features/auth/views/register_page.dart';
import 'package:peace_channel/features/events/services/event_draft_service.dart';
import 'package:peace_channel/shared/widgets/app_shell.dart';
import 'package:peace_channel/shared/widgets/branded_splash_view.dart';

enum _UnauthenticatedStage {
  onboarding,
  login,
  register,
}

/// Top-level gate coordinating branded startup splash + Firebase initialization,
/// Version Check, Onboarding, Login/Register, and the authenticated [AppShell].
class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    this.authController,
    this.authRepository,
    this.versionService,
    this.initializeFirebase,
    this.skipOnboarding = false,
  });

  final AuthController? authController;
  final AuthRepository? authRepository;
  final VersionService? versionService;
  final Future<bool> Function()? initializeFirebase;
  final bool skipOnboarding;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  AuthController? _controller;
  late final bool _ownsController;
  late final VersionService _versionService;
  late _UnauthenticatedStage _stage;
  bool _versionChecked = false;
  bool _splashDone = false;
  bool _firebaseReady = false;
  bool _draftRecoveryChecked = false;
  bool _draftRecoveryDone = false;
  EventDraftRecovery? _recoveredEventDraft;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.authController == null;
    _versionService = widget.versionService ?? VersionService();
    _stage = widget.skipOnboarding
        ? _UnauthenticatedStage.login
        : _UnauthenticatedStage.onboarding;

    if (widget.authController != null) {
      // Fast-path for widget tests injecting a pre-built AuthController.
      _splashDone = true;
      _firebaseReady = true;
      _draftRecoveryDone = true;
      _controller = widget.authController;
      _controller!.addListener(_onAuthChanged);
      unawaited(_checkVersion());
    } else {
      // Render BrandedSplashView immediately while initializing Firebase in parallel.
      unawaited(_initFirebase());
    }
  }

  @override
  void dispose() {
    _controller?.removeListener(_onAuthChanged);
    if (_ownsController) {
      _controller?.dispose();
    }
    super.dispose();
  }

  Future<void> _initFirebase() async {
    await (widget.initializeFirebase ?? FirebaseService.initialize)();
    if (!mounted) return;
    // Create AuthController immediately so auth + cache resolution run in
    // parallel with BrandedSplashView's entrance animation.
    final controller = AuthController(repository: widget.authRepository);
    controller.addListener(_onAuthChanged);
    setState(() {
      _firebaseReady = true;
      _controller = controller;
    });
    unawaited(_recoverLostDraft());
    _tryCompleteStartup();
  }

  Future<void> _recoverLostDraft() async {
    if (_draftRecoveryChecked) return;
    _draftRecoveryChecked = true;
    try {
      final recovered = await EventDraftService.recoverLostCameraDraft();
      if (!mounted || recovered == null) return;
      setState(() {
        _recoveredEventDraft = recovered;
      });
    } catch (_) {
      // Never block startup on draft recovery failures.
    } finally {
      if (mounted) {
        setState(() {
          _draftRecoveryDone = true;
        });
      }
    }
  }

  void _onSplashComplete() {
    if (!mounted) return;
    setState(() {
      _splashDone = true;
    });
    _tryCompleteStartup();
  }

  void _tryCompleteStartup() {
    if (!_splashDone || !_firebaseReady) return;
    unawaited(_checkVersion());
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
    final controller = _controller;
    if (controller == null) return;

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
    await controller.signOut();
  }

  Widget _buildCurrentView() {
    final controller = _controller;
    if (!_splashDone ||
        !_firebaseReady ||
        !_draftRecoveryDone ||
        controller == null ||
        controller.status == AuthStatus.initializing) {
      return BrandedSplashView(
        key: const ValueKey<String>('splash'),
        onAnimationComplete: _onSplashComplete,
      );
    }

    switch (controller.status) {
      case AuthStatus.initializing:
        return BrandedSplashView(
          key: const ValueKey<String>('splash'),
          onAnimationComplete: _onSplashComplete,
        );
      case AuthStatus.unauthenticated:
        switch (_stage) {
          case _UnauthenticatedStage.onboarding:
            return OnboardingPage(
              key: const ValueKey<String>('onboarding'),
              onFinished: () =>
                  setState(() => _stage = _UnauthenticatedStage.login),
            );
          case _UnauthenticatedStage.login:
            return LoginPage(
              key: const ValueKey<String>('login'),
              controller: controller,
              onRegisterTap: () =>
                  setState(() => _stage = _UnauthenticatedStage.register),
            );
          case _UnauthenticatedStage.register:
            return PopScope(
              key: const ValueKey<String>('register'),
              canPop: false,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop) {
                  setState(() => _stage = _UnauthenticatedStage.login);
                }
              },
              child: RegisterPage(
                controller: controller,
                onBackToLogin: () =>
                    setState(() => _stage = _UnauthenticatedStage.login),
              ),
            );
        }
      case AuthStatus.authenticated:
        final profile = controller.profile;
        final recovery = _recoveredEventDraft;
        if (recovery != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _recoveredEventDraft == recovery) {
              setState(() => _recoveredEventDraft = null);
            }
          });
        }
        return AppShell(
          key: const ValueKey<String>('authenticated'),
          userProfile: profile,
          isCoordinator: profile?.isCoordinator ?? true,
          initialEventRecovery: recovery,
          onLogoutTap: _confirmLogout,
          onUpdateProfile: (name, phone, gender) => controller.updateProfile(
            fullName: name,
            phone: phone,
            gender: gender,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: _buildCurrentView(),
    );
  }
}
