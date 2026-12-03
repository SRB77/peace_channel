import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/constants/app_assets.dart';
import 'package:peace_channel/core/theme/app_theme.dart';

/// Branded launch view displaying the Peace Channel & NEISSR splash graphic
/// with a decode-safe small-to-big pop-up animation.
class BrandedSplashView extends StatefulWidget {
  const BrandedSplashView({
    super.key,
    this.onAnimationComplete,
    this.duration = const Duration(milliseconds: 900),
  });

  final VoidCallback? onAnimationComplete;
  final Duration duration;

  @override
  State<BrandedSplashView> createState() => _BrandedSplashViewState();
}

class _BrandedSplashViewState extends State<BrandedSplashView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _opacityAnimation;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 0.18, end: 1.05).chain(
          CurveTween(curve: Curves.easeOutCubic),
        ),
        weight: 70,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 1.05, end: 1.0).chain(
          CurveTween(curve: Curves.easeInOut),
        ),
        weight: 15,
      ),
      TweenSequenceItem<double>(
        tween: ConstantTween<double>(1.0),
        weight: 15,
      ),
    ]).animate(_controller);

    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
      ),
    );

    _controller.addStatusListener(_handleStatusChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      unawaited(_precacheAndAnimate());
    }
  }

  Future<void> _precacheAndAnimate() async {
    try {
      await Future.any<void>([
        precacheImage(const AssetImage(AppAssets.splash), context),
        Future<void>.delayed(const Duration(milliseconds: 80)),
      ]);
    } catch (_) {
      // Proceed even if precaching fails in constrained test environments.
    }
    if (mounted && !_controller.isAnimating && !_controller.isCompleted) {
      _controller.forward();
    }
  }

  void _handleStatusChanged(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      widget.onAnimationComplete?.call();
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_handleStatusChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: FadeTransition(
              opacity: _opacityAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: Image.asset(
                  AppAssets.splash,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
