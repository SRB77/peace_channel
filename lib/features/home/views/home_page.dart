import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/services/app_image_cache.dart';
import 'package:peace_channel/core/theme/app_theme.dart';
import 'package:peace_channel/features/home/controllers/home_controller.dart';
import 'package:peace_channel/features/home/models/event_model.dart';
import 'package:peace_channel/features/home/services/home_repository.dart';
import 'package:peace_channel/shared/widgets/state_views.dart';

/// Home feed displaying Peace Channel events strictly matching the reference
/// Home screen layout (`Events` header, `Create Event` button, search toggle,
/// and full-bleed photo event cards) with loading/empty/error states.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.repository,
    this.controller,
    this.onCreateEventTap,
  });

  final HomeRepository? repository;
  final HomeController? controller;
  final VoidCallback? onCreateEventTap;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const int _batchSize = 5;

  late final HomeController _controller;
  late final bool _ownsController;
  final TextEditingController _searchController = TextEditingController();
  bool _isSearchOpen = false;
  int _visibleCount = _batchSize;
  String _lastPrecacheSignature = '';

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ?? HomeController(repository: widget.repository);
    _controller.addListener(_onControllerChanged);
    _controller.loadEvents();
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    _searchController.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _toggleSearch() {
    setState(() {
      _isSearchOpen = !_isSearchOpen;
      if (!_isSearchOpen) {
        _searchController.clear();
        _visibleCount = _batchSize;
        _controller.setSearchQuery('');
      }
    });
  }

  void _onSearchChanged(String query) {
    setState(() {
      _visibleCount = _batchSize;
    });
    _controller.setSearchQuery(query);
  }

  void _onClearSearch() {
    _searchController.clear();
    setState(() {
      _visibleCount = _batchSize;
    });
    _controller.setSearchQuery('');
  }

  Future<void> _onRefresh() {
    setState(() {
      _visibleCount = _batchSize;
    });
    return _controller.refresh();
  }

  bool _handleScrollNotification(
    ScrollNotification notification,
    int totalCount,
  ) {
    if (notification.metrics.axis == Axis.vertical &&
        notification.metrics.extentAfter < 300) {
      var nextVisibleCount = _visibleCount;
      if (_visibleCount < totalCount) {
        nextVisibleCount = (_visibleCount + _batchSize).clamp(0, totalCount);
        setState(() {
          _visibleCount = nextVisibleCount;
        });
      }
      if (nextVisibleCount >= totalCount - _batchSize &&
          (notification is ScrollEndNotification ||
              (notification is ScrollUpdateNotification &&
                  !_controller.isLoadingMore &&
                  _controller.hasMore))) {
        unawaited(_controller.loadMoreEvents());
      }
    }
    return false;
  }

  void _scheduleUpcomingPrecache(
    List<EventModel> filteredEvents,
    int itemCount,
  ) {
    if (itemCount >= filteredEvents.length) return;
    final upcomingUrls = filteredEvents
        .skip(itemCount)
        .map((e) => e.photo)
        .where((url) => url.isNotEmpty)
        .take(3)
        .toList(growable: false);
    if (upcomingUrls.isEmpty) return;

    final signature = '$itemCount:${upcomingUrls.join('|')}';
    if (signature == _lastPrecacheSignature) return;
    _lastPrecacheSignature = signature;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AppImageCache.precacheUrls(context, upcomingUrls, maxCount: 3);
    });
  }

  void _openEventDetail(EventModel event) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _EventDetailSheet(event: event),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _HomeHeader(
          isSearchOpen: _isSearchOpen,
          searchController: _searchController,
          searchQuery: _controller.searchQuery,
          onCreateEventTap: widget.onCreateEventTap,
          onToggleSearch: _toggleSearch,
          onSearchChanged: _onSearchChanged,
          onClearSearch: _onClearSearch,
        ),
        Expanded(
          child: _buildBody(),
        ),
      ],
    );
  }

  Widget _buildBody() {
    switch (_controller.status) {
      case HomeStatus.loading:
        return const LoadingView(message: 'Loading Peace Channel events...');
      case HomeStatus.error:
        return ErrorView(
          message: _controller.errorMessage ??
              'Unable to load events. Please try again.',
          onRetry: _controller.loadEvents,
        );
      case HomeStatus.empty:
        return RefreshIndicator(
          color: AppColors.primaryBlue,
          onRefresh: _onRefresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              SizedBox(
                height: 420,
                child: EmptyView(
                  title: 'No events yet',
                  subtitle:
                      'Check back soon for upcoming Peace Channel activities.',
                  actionLabel: 'Refresh',
                  onAction: _onRefresh,
                ),
              ),
            ],
          ),
        );
      case HomeStatus.success:
        final filteredEvents = _controller.filteredEvents;
        if (filteredEvents.isEmpty) {
          return EmptyView(
            title: 'No matching events',
            subtitle: 'Try clearing your search or selecting another category.',
            actionLabel: 'Clear filters',
            onAction: () {
              _searchController.clear();
              setState(() {
                _visibleCount = _batchSize;
              });
              _controller.clearFilters();
            },
          );
        }

        final itemCount = _visibleCount.clamp(0, filteredEvents.length);
        _scheduleUpcomingPrecache(filteredEvents, itemCount);
        final showLoadingMore = _controller.isLoadingMore;

        return RefreshIndicator(
          color: AppColors.primaryBlue,
          onRefresh: _onRefresh,
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) =>
                _handleScrollNotification(notification, filteredEvents.length),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
              itemCount: itemCount + (showLoadingMore ? 1 : 0),
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (context, index) {
                if (index >= itemCount) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ),
                  );
                }
                final event = filteredEvents[index];
                return RepaintBoundary(
                  child: _EventCard(
                    event: event,
                    onTap: () => _openEventDetail(event),
                  ),
                );
              },
            ),
          ),
        );
    }
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.isSearchOpen,
    required this.searchController,
    required this.searchQuery,
    required this.onCreateEventTap,
    required this.onToggleSearch,
    required this.onSearchChanged,
    required this.onClearSearch,
  });

  final bool isSearchOpen;
  final TextEditingController searchController;
  final String searchQuery;
  final VoidCallback? onCreateEventTap;
  final VoidCallback onToggleSearch;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 14),
      child: Column(
        children: [
          Row(
            children: [
              const Text(
                'Events',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: onCreateEventTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 10,
                  ),
                  minimumSize: const Size(0, 40),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Create Event',
                  style: TextStyle(
                    fontFamily: 'Lato',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              InkWell(
                onTap: onToggleSearch,
                customBorder: const CircleBorder(),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSearchOpen
                        ? AppColors.lightTint
                        : AppColors.surface,
                    border: Border.all(
                      color: AppColors.primaryBlue,
                      width: 1.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    isSearchOpen ? Icons.close : Icons.search,
                    color: AppColors.primaryBlue,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
          if (isSearchOpen) ...[
            const SizedBox(height: 12),
            TextField(
              controller: searchController,
              onChanged: onSearchChanged,
              autofocus: true,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search events, districts, or topics',
                prefixIcon: const Icon(
                  Icons.search,
                  color: AppColors.placeholder,
                ),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        onPressed: onClearSearch,
                        icon: const Icon(
                          Icons.close,
                          color: AppColors.textMuted,
                        ),
                      )
                    : null,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({
    required this.event,
    required this.onTap,
  });

  final EventModel event;
  final VoidCallback onTap;

  String _cardTitle() {
    final category = event.type.isNotEmpty
        ? event.type
        : event.eventType;
    if (category.isNotEmpty &&
        !event.displayTitle.toLowerCase().contains(category.toLowerCase())) {
      return '${event.displayTitle} ($category)';
    }
    return event.displayTitle;
  }

  String _cardSubtitle() {
    final locationParts = <String>[
      if (event.place.isNotEmpty) event.place,
      if (event.district.isNotEmpty) event.district,
    ];
    final location = locationParts.isNotEmpty
        ? locationParts.join(', ')
        : event.locationSummary;
    final date = event.formattedStartDate;
    if (date.isNotEmpty) {
      return '$location | $date';
    }
    return location;
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: 198,
        width: double.infinity,
        child: Material(
          color: AppColors.lightTint,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _EventImage(photoUrl: event.photo, height: 198),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.20),
                        Colors.black.withValues(alpha: 0.78),
                      ],
                      stops: const [0.0, 0.36, 0.72],
                    ),
                  ),
                ),
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 14,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _cardTitle(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Lato',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _cardSubtitle(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Lato',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w400,
                          height: 1.3,
                          color: Colors.white.withValues(alpha: 0.92),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EventImage extends StatelessWidget {
  const _EventImage({
    required this.photoUrl,
    required this.height,
  });

  final String photoUrl;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (photoUrl.isEmpty) {
      return _ImagePlaceholder(height: height);
    }

    return CachedNetworkImage(
      imageUrl: photoUrl,
      cacheManager: AppImageCache.instance,
      maxWidthDiskCache: 800,
      memCacheWidth: 800,
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      fadeInDuration: const Duration(milliseconds: 120),
      fadeOutDuration: const Duration(milliseconds: 80),
      useOldImageOnUrlChange: true,
      placeholder: (_, _) => Container(
        height: height,
        width: double.infinity,
        color: AppColors.lightTint,
      ),
      errorWidget: (_, _, _) => _ImagePlaceholder(height: height),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      color: AppColors.lightTint,
      alignment: Alignment.center,
      child: const Icon(
        Icons.event_outlined,
        size: 44,
        color: AppColors.primaryBlue,
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.lightTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: 'Lato',
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.primaryBlue,
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: AppColors.textMuted),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 13,
                ),
          ),
        ),
      ],
    );
  }
}

class _ParticipantSummary extends StatelessWidget {
  const _ParticipantSummary({
    required this.male,
    required this.female,
  });

  final int male;
  final int female;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.lightTint.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.groups_outlined,
            size: 16,
            color: AppColors.primaryBlue,
          ),
          const SizedBox(width: 6),
          Text(
            'Male: $male  •  Female: $female',
            style: const TextStyle(
              fontFamily: 'Lato',
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _EventDetailSheet extends StatelessWidget {
  const _EventDetailSheet({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        builder: (context, scrollController) {
          return SingleChildScrollView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: _EventImage(photoUrl: event.photo, height: 200),
                ),
                const SizedBox(height: 14),
                _CategoryPill(label: event.displayCategory),
                const SizedBox(height: 10),
                Text(
                  event.displayTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                _MetaRow(
                  icon: Icons.calendar_today_outlined,
                  text: event.formattedDateRange,
                ),
                const SizedBox(height: 6),
                _MetaRow(
                  icon: Icons.location_on_outlined,
                  text: event.locationSummary,
                ),
                const SizedBox(height: 12),
                _ParticipantSummary(
                  male: event.male,
                  female: event.female,
                ),
                if (event.description.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    'About this event',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    event.description,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          height: 1.45,
                        ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
