import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/theme/app_theme.dart';
import 'package:peace_channel/features/events/models/event_category.dart';
import 'package:peace_channel/features/events/services/event_repository.dart';
import 'package:peace_channel/features/events/services/peace_education_repository.dart';
import 'package:peace_channel/features/events/services/research_repository.dart';
import 'package:peace_channel/features/events/services/success_story_repository.dart';
import 'package:peace_channel/features/events/views/create_event_form_page.dart';
import 'package:peace_channel/features/events/views/peace_education_page.dart';
import 'package:peace_channel/features/events/views/research_publication_form_page.dart';
import 'package:peace_channel/features/events/views/success_story_form_page.dart';
import 'package:peace_channel/shared/widgets/user_avatar.dart';

/// Screen allowing field animators to search and choose a Peace Channel event
/// type to create.
class CreateEventPage extends StatefulWidget {
  const CreateEventPage({
    super.key,
    this.userName = 'Anto',
    this.avatarUrl,
    this.onCategorySelected,
    this.eventRepository,
    this.peaceEducationRepository,
    this.researchRepository,
    this.successStoryRepository,
    this.onEventCreated,
  });

  /// Display name shown in the top greeting.
  final String userName;

  /// Optional profile image URL for the circular avatar.
  final String? avatarUrl;

  /// Called when the user taps an event category card.
  ///
  /// When omitted, standard event categories open [CreateEventFormPage].
  final ValueChanged<EventCategory>? onCategorySelected;

  /// Optional repository passed to [CreateEventFormPage].
  final EventRepository? eventRepository;

  /// Optional repository passed to [PeaceEducationPage].
  final PeaceEducationRepository? peaceEducationRepository;

  /// Optional repository passed to [ResearchPublicationFormPage].
  final ResearchRepository? researchRepository;

  /// Optional repository passed to [SuccessStoryFormPage].
  final SuccessStoryRepository? successStoryRepository;

  /// Optional callback invoked when an event is submitted.
  final VoidCallback? onEventCreated;

  @override
  State<CreateEventPage> createState() => _CreateEventPageState();
}

class _CreateEventPageState extends State<CreateEventPage> {
  static const Color _searchFillColor = Color(0xFFF3F4F6);

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<EventCategory> get _filteredCategories {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) {
      return EventCategory.all;
    }
    return EventCategory.all
        .where((category) => category.title.toLowerCase().contains(query))
        .toList(growable: false);
  }

  void _handleCategoryTap(EventCategory category) {
    final callback = widget.onCategorySelected;
    if (callback != null) {
      callback(category);
      return;
    }

    if (category.usesStandardEventForm) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => CreateEventFormPage(
            category: category,
            repository: widget.eventRepository,
            onSubmitted: widget.onEventCreated,
          ),
        ),
      );
      return;
    }

    if (category.id == 'peace_education') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PeaceEducationPage(
            repository: widget.peaceEducationRepository,
          ),
        ),
      );
      return;
    }

    if (category.id == 'research_publications') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ResearchPublicationFormPage(
            repository: widget.researchRepository,
            onSubmitted: widget.onEventCreated,
          ),
        ),
      );
      return;
    }

    if (category.id == 'success_story') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SuccessStoryFormPage(
            repository: widget.successStoryRepository,
            onSubmitted: widget.onEventCreated,
          ),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${category.title} form coming next'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _searchQuery = '');
  }

  @override
  Widget build(BuildContext context) {
    final categories = _filteredCategories;

    return ColoredBox(
      color: AppColors.surface,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _GreetingHeader(
                    userName: widget.userName,
                    avatarUrl: widget.avatarUrl,
                  ),
                  const SizedBox(height: 18),
                  _SearchField(
                    controller: _searchController,
                    fillColor: _searchFillColor,
                    hasQuery: _searchQuery.isNotEmpty,
                    onChanged: (value) => setState(() => _searchQuery = value),
                    onClear: _clearSearch,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Choose Event Type',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 20,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
              ),
            ),
          ),
          if (categories.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptySearchState(),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 14,
                  childAspectRatio: 0.80,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final category = categories[index];
                    return _EventCategoryCard(
                      category: category,
                      onTap: () => _handleCategoryTap(category),
                    );
                  },
                  childCount: categories.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _GreetingHeader extends StatelessWidget {
  const _GreetingHeader({
    required this.userName,
    this.avatarUrl,
  });

  final String userName;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      'Hey $userName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        fontFamily: 'Poppins',
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.waving_hand_outlined,
                    size: 20,
                    color: AppColors.textPrimary,
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                'Create Event',
                style: textTheme.headlineSmall?.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        UserAvatar(
          size: 56,
          avatarUrl: avatarUrl,
          fallbackInitial: userName,
          borderWidth: 1.5,
        ),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.fillColor,
    required this.hasQuery,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final Color fillColor;
  final bool hasQuery;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    );

    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
        fontSize: 15,
        color: AppColors.textPrimary,
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: fillColor,
        hintText: 'Search',
        hintStyle: const TextStyle(
          fontSize: 15,
          color: AppColors.textMuted,
        ),
        prefixIcon: const Icon(
          Icons.search,
          color: AppColors.textPrimary,
          size: 22,
        ),
        suffixIcon: hasQuery
            ? IconButton(
                icon: const Icon(
                  Icons.close,
                  color: AppColors.textMuted,
                  size: 20,
                ),
                onPressed: onClear,
                tooltip: 'Clear search',
              )
            : null,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: border,
      ),
    );
  }
}

class _EventCategoryCard extends StatelessWidget {
  const _EventCategoryCard({
    required this.category,
    required this.onTap,
  });

  final EventCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(14);

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: borderRadius,
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: borderRadius,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Image.asset(
                    category.assetPath,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                flex: 2,
                child: Center(
                  child: Text(
                    category.title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptySearchState extends StatelessWidget {
  const _EmptySearchState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 40,
            color: AppColors.placeholder,
          ),
          const SizedBox(height: 10),
          Text(
            'No matching event types',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontSize: 15,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
