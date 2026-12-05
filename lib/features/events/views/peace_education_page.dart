import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/constants/app_assets.dart';
import 'package:peace_channel/core/services/external_link_service.dart';
import 'package:peace_channel/core/theme/app_theme.dart';
import 'package:peace_channel/features/events/controllers/peace_education_controller.dart';
import 'package:peace_channel/features/events/models/peace_education_model.dart';
import 'package:peace_channel/features/events/services/peace_education_repository.dart';
import 'package:peace_channel/shared/widgets/state_views.dart';

/// Displays Peace Education e-content from Firestore `peace_education` with
/// a horizontal image carousel, expandable descriptions, and YouTube links.
class PeaceEducationPage extends StatefulWidget {
  const PeaceEducationPage({
    super.key,
    this.repository,
    this.controller,
    this.onYoutubeTap,
  });

  final PeaceEducationRepository? repository;
  final PeaceEducationController? controller;

  /// Optional override for testing YouTube link taps without launching URLs.
  final ValueChanged<String>? onYoutubeTap;

  @override
  State<PeaceEducationPage> createState() => _PeaceEducationPageState();
}

class _PeaceEducationPageState extends State<PeaceEducationPage> {
  late final PeaceEducationController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ??
        PeaceEducationController(repository: widget.repository);
    _controller.addListener(_onControllerChanged);
    unawaited(_controller.load());
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    InkWell(
                      onTap: () => Navigator.of(context).maybePop(),
                      borderRadius: BorderRadius.circular(8),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 20,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Peace Education',
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontSize: 23,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Find a library of e-content about our peace channel movement',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 14.5,
                        color: AppColors.textPrimary,
                        height: 1.35,
                      ),
                ),
              ],
            ),
          ),
          Expanded(
            child: switch (_controller.status) {
              PeaceEducationStatus.loading => const LoadingView(
                  message: 'Loading Peace Education...',
                ),
              PeaceEducationStatus.empty => EmptyView(
                  title: 'No Peace Education Content',
                  subtitle: 'E-content and video resources will appear here.',
                  onAction: _controller.load,
                ),
              PeaceEducationStatus.error => ErrorView(
                  message: _controller.errorMessage ??
                      'Unable to load Peace Education content.',
                  onRetry: _controller.load,
                ),
              PeaceEducationStatus.success => RefreshIndicator(
                  color: AppColors.primaryBlue,
                  onRefresh: _controller.refresh,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
                    itemCount: _controller.items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
                    itemBuilder: (context, index) => _PeaceEducationCard(
                      item: _controller.items[index],
                      onYoutubeTap: widget.onYoutubeTap ??
                          (url) => ExternalLinkService.openUrl(context, url),
                    ),
                  ),
                ),
            },
          ),
        ],
      ),
    );
  }
}

class _PeaceEducationCard extends StatefulWidget {
  const _PeaceEducationCard({
    required this.item,
    required this.onYoutubeTap,
  });

  final PeaceEducationModel item;
  final ValueChanged<String> onYoutubeTap;

  @override
  State<_PeaceEducationCard> createState() => _PeaceEducationCardState();
}

class _PeaceEducationCardState extends State<_PeaceEducationCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ImageCarousel(images: item.images),
          const SizedBox(height: 12),
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.displayTitle,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                        ),
                        if (item.dateLabel.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            item.dateLabel,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  fontSize: 14,
                                  color: AppColors.textMuted,
                                ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: _isExpanded ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(
                      Icons.keyboard_double_arrow_down,
                      size: 24,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: _isExpanded
                ? Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (item.description.isNotEmpty) ...[
                          Text(
                            item.description,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  fontSize: 14.5,
                                  color: AppColors.textPrimary,
                                  height: 1.4,
                                ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        if (item.links.isNotEmpty)
                          SizedBox(
                            height: 54,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: item.links.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 10),
                              itemBuilder: (context, index) =>
                                  _YoutubeWatchButton(
                                onTap: () =>
                                    widget.onYoutubeTap(item.links[index]),
                              ),
                            ),
                          ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _ImageCarousel extends StatefulWidget {
  const _ImageCarousel({required this.images});

  final List<String> images;

  @override
  State<_ImageCarousel> createState() => _ImageCarouselState();
}

class _ImageCarouselState extends State<_ImageCarousel> {
  late final PageController _pageController;
  Timer? _autoScrollTimer;
  int _activePage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _startAutoScroll();
  }

  @override
  void didUpdateWidget(covariant _ImageCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.images.length != widget.images.length) {
      _activePage = 0;
      _startAutoScroll();
    }
  }

  void _startAutoScroll() {
    _autoScrollTimer?.cancel();
    if (widget.images.length <= 1) return;
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final nextPage = (_activePage + 1) % widget.images.length;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.images.isEmpty) {
      return Container(
        height: 196,
        decoration: BoxDecoration(
          color: AppColors.lightTint,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Icon(
            Icons.menu_book_outlined,
            size: 48,
            color: AppColors.primaryBlue,
          ),
        ),
      );
    }

    return SizedBox(
      height: 196,
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: PageView.builder(
              controller: _pageController,
              itemCount: widget.images.length,
              onPageChanged: (index) => setState(() => _activePage = index),
              itemBuilder: (context, index) => Image.network(
                widget.images[index],
                fit: BoxFit.cover,
                width: double.infinity,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const ColoredBox(
                    color: AppColors.lightTint,
                    child: Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  );
                },
                errorBuilder: (_, _, _) => const ColoredBox(
                  color: AppColors.lightTint,
                  child: Center(
                    child: Icon(
                      Icons.image_not_supported_outlined,
                      size: 40,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (widget.images.length > 1)
            Positioned(
              bottom: 8,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List<Widget>.generate(
                  widget.images.length,
                  (index) => Container(
                    width: _activePage == index ? 16 : 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: _activePage == index
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _YoutubeWatchButton extends StatelessWidget {
  const _YoutubeWatchButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFD1D5DB)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                AppAssets.youtube,
                width: 30,
                height: 22,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.play_circle_fill,
                  color: Color(0xFFFF0000),
                  size: 26,
                ),
              ),
              const SizedBox(width: 8),
              const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Watch on',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textMuted,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    'YouTube',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      height: 1.15,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
