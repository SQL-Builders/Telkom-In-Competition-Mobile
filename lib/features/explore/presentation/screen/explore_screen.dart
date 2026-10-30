import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/explore/data/models/competition.dart';
import 'package:app/features/explore/presentation/controller/explore_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _submitSearch() => FocusManager.instance.primaryFocus?.unfocus();

  Future<void> _openFilters() async {
    final current = ref.read(exploreControllerProvider).filters;
    final filters = await showModalBottomSheet<CompetitionFilters>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (context) => _FilterSheet(initialFilters: current),
    );
    if (filters != null && mounted) {
      ref.read(exploreControllerProvider.notifier).setFilters(filters);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ColoredBox(
                color: AppColors.surface,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 28, 20, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Explore Competitions',
                        style: Theme.of(context).textTheme.headlineLarge
                            ?.copyWith(fontSize: 26, letterSpacing: -0.7),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Find your next opportunity to grow.',
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 20),
                      _SearchBar(
                        controller: _searchController,
                        onChanged: ref
                            .read(exploreControllerProvider.notifier)
                            .setQuery,
                        onSubmitted: (_) => _submitSearch(),
                        onSearch: _submitSearch,
                        onClear: () {
                          _searchController.clear();
                          ref
                              .read(exploreControllerProvider.notifier)
                              .setQuery('');
                        },
                      ),
                      const SizedBox(height: 16),
                      const _CategoryChips(),
                      const SizedBox(height: 20),
                      _ResultsToolbar(onFilterTap: _openFilters),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _TeammateBanner(),
                    const SizedBox(height: 18),
                    _CompetitionResults(
                      onClearFilters: () {
                        _searchController.clear();
                        ref
                            .read(exploreControllerProvider.notifier)
                            .clearFilters();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.onChanged,
    required this.onSubmitted,
    required this.onSearch,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onSearch;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A202127),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 7, 4),
        child: Row(
          children: [
            const Icon(Icons.search_rounded, color: AppColors.muted, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                onSubmitted: onSubmitted,
                textInputAction: TextInputAction.search,
                style: const TextStyle(fontSize: 14, color: AppColors.ink),
                decoration: const InputDecoration(
                  hintText: 'Search competitions...',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) => value.text.isEmpty
                  ? const SizedBox.shrink()
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: onClear,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close_rounded, size: 19),
                      color: AppColors.muted,
                    ),
            ),
            SizedBox(
              width: 38,
              height: 38,
              child: IconButton.filled(
                tooltip: 'Search',
                onPressed: onSearch,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primaryLight,
                  foregroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                  padding: EdgeInsets.zero,
                ),
                icon: const Icon(Icons.arrow_forward_rounded, size: 19),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChips extends ConsumerWidget {
  const _CategoryChips();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(
      exploreControllerProvider.select((state) => state.category),
    );
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: exploreCategories.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = exploreCategories[index];
          final isSelected = selected == category;
          return ChoiceChip(
            label: Text(category),
            selected: isSelected,
            showCheckmark: false,
            onSelected: (_) => ref
                .read(exploreControllerProvider.notifier)
                .setCategory(category),
            labelStyle: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : AppColors.textSecondary,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 8),
            side: BorderSide(
              color: isSelected ? AppColors.primary : AppColors.border,
            ),
            backgroundColor: AppColors.surface,
            selectedColor: AppColors.primary,
            shape: const StadiumBorder(),
          );
        },
      ),
    );
  }
}

class _ResultsToolbar extends ConsumerWidget {
  const _ResultsToolbar({required this.onFilterTap});

  final VoidCallback onFilterTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = ref.watch(
      exploreControllerProvider.select((state) => state.visibleCompetitions),
    );
    final isAscending = ref.watch(
      exploreControllerProvider.select((state) => state.isAscending),
    );
    final activeFilters = ref.watch(
      exploreControllerProvider.select((state) => state.filters.activeCount),
    );
    final countLabel = results.length == 1
        ? 'competition found'
        : 'competitions found';

    return Row(
      children: [
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${results.length} ',
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextSpan(text: countLabel),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ),
        _ToolbarButton(
          icon: Icons.tune_rounded,
          label: 'Filter',
          badgeCount: activeFilters,
          onPressed: onFilterTap,
        ),
        const SizedBox(width: 8),
        _ToolbarButton(
          icon: Icons.swap_vert_rounded,
          label: isAscending ? 'Deadline' : 'Latest',
          onPressed: ref.read(exploreControllerProvider.notifier).toggleSort,
        ),
      ],
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(icon, size: 16),
          if (badgeCount > 0)
            Positioned(
              right: -4,
              top: -4,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
      label: Text(label, maxLines: 1),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 42),
        padding: const EdgeInsets.symmetric(horizontal: 11),
        foregroundColor: AppColors.textSecondary,
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

class _TeammateBanner extends StatelessWidget {
  const _TeammateBanner();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFFFAFB),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            icon: const Icon(Icons.groups_rounded, color: AppColors.primary),
            title: const Text('Coming soon'),
            content: const Text(
              'We’re working on a way to help you find teammates with complementary skills.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Got it'),
              ),
            ],
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFFFD2DA)),
          ),
          child: Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const SizedBox(
                  width: 48,
                  height: 48,
                  child: Icon(
                    Icons.person_outline_rounded,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'FUTURE FEATURE',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 9,
                        letterSpacing: 0.7,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Looking for teammates?',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Discover people with complementary skills.',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: AppColors.muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.ink,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompetitionResults extends ConsumerWidget {
  const _CompetitionResults({required this.onClearFilters});

  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(exploreControllerProvider);
    final competitions = state.visibleCompetitions;
    if (state.errorMessage case final message?) {
      return _MessageState(
        icon: Icons.cloud_off_outlined,
        title: 'Couldn’t load competitions',
        message: message,
        actionLabel: 'Try again',
        onAction: ref.read(exploreControllerProvider.notifier).reload,
      );
    }
    if (competitions.isEmpty) {
      return _MessageState(
        icon: Icons.search_off_rounded,
        title: 'No competitions found',
        message: 'Try another search or clear your filters to see more opportunities.',
        actionLabel: 'Clear filters',
        onAction: onClearFilters,
      );
    }

    return Column(
      children: [
        for (final competition in competitions) ...[
          _CompetitionCard(
            competition: competition,
            isBookmarked: state.bookmarkedIds.contains(competition.id),
            onBookmark: () => ref
                .read(exploreControllerProvider.notifier)
                .toggleBookmark(competition.id),
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Competition details will be available soon.'),
              ),
            ),
          ),
          if (competition != competitions.last) const SizedBox(height: 13),
        ],
      ],
    );
  }
}

class _CompetitionCard extends StatelessWidget {
  const _CompetitionCard({
    required this.competition,
    required this.isBookmarked,
    required this.onBookmark,
    required this.onTap,
  });

  final Competition competition;
  final bool isBookmarked;
  final VoidCallback onBookmark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x080F172A),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 112,
                height: 150,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _CompetitionPoster(competition: competition),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 6,
                              ),
                              child: Text(
                                competition.category,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                        SizedBox(
                          width: 34,
                          height: 34,
                          child: IconButton(
                            tooltip: isBookmarked
                                ? 'Remove bookmark'
                                : 'Bookmark',
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            onPressed: onBookmark,
                            style: IconButton.styleFrom(
                              backgroundColor: isBookmarked
                                  ? AppColors.primaryLight
                                  : Colors.transparent,
                              foregroundColor: isBookmarked
                                  ? AppColors.primary
                                  : AppColors.ink,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: Icon(
                              isBookmarked
                                  ? Icons.bookmark_rounded
                                  : Icons.bookmark_border_rounded,
                              size: 19,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      competition.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 14,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 5,
                      children: [
                        _MetaItem(
                          icon: Icons.calendar_today_outlined,
                          label: MaterialLocalizations.of(context)
                              .formatMediumDate(competition.deadline),
                        ),
                        _MetaItem(
                          icon: competition.format == CompetitionFormat.offline
                              ? Icons.location_on_outlined
                              : Icons.language_rounded,
                          label: competition.format.label,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompetitionPoster extends StatelessWidget {
  const _CompetitionPoster({required this.competition});

  final Competition competition;

  @override
  Widget build(BuildContext context) {
    if (competition.posterUrl case final url?) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            _FallbackPoster(competition: competition),
      );
    }
    return _FallbackPoster(competition: competition);
  }
}

class _FallbackPoster extends StatelessWidget {
  const _FallbackPoster({required this.competition});

  final Competition competition;

  @override
  Widget build(BuildContext context) {
    final colors = switch (competition.category) {
      'UI/UX Design' => const [Color(0xFFF02C52), Color(0xFFB9082F)],
      'Programming' => const [Color(0xFF45464D), Color(0xFF202127)],
      'Data Science' => const [Color(0xFFEE4868), Color(0xFFC30B37)],
      _ => const [Color(0xFF45464D), Color(0xFF202127)],
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.emoji_events_rounded, color: Colors.white, size: 12),
                SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Telkom-In-Competition',
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 6,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              competition.category.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFFDADAE0),
                fontSize: 7,
                letterSpacing: 0.8,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              competition.title,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                height: 1.12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              '${competition.deadline.year}',
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Color(0xFFDADAE0),
                fontSize: 8,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 13, color: AppColors.muted),
      const SizedBox(width: 4),
      Text(label, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
    ],
  );
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      children: [
        Icon(icon, size: 34, color: AppColors.muted),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 16,
            color: AppColors.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, color: AppColors.muted),
        ),
        const SizedBox(height: 12),
        TextButton(onPressed: onAction, child: Text(actionLabel)),
      ],
    ),
  );
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initialFilters});

  final CompetitionFilters initialFilters;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late Set<CompetitionFormat> _formats;
  late Set<DeadlineStatus> _statuses;

  @override
  void initState() {
    super.initState();
    _formats = {...widget.initialFilters.formats};
    _statuses = {...widget.initialFilters.deadlineStatuses};
  }

  void _toggleFormat(CompetitionFormat format) => setState(() {
    if (!_formats.add(format)) _formats.remove(format);
  });

  void _toggleStatus(DeadlineStatus status) => setState(() {
    if (!_statuses.add(status)) _statuses.remove(status);
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Filter competitions',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Close filters',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _formats = {};
                    _statuses = {};
                  }),
                  child: const Text('Reset'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const _FilterHeading('Competition format'),
            const SizedBox(height: 4),
            for (final format in CompetitionFormat.values)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(format.label),
                value: _formats.contains(format),
                onChanged: (_) => _toggleFormat(format),
              ),
            const SizedBox(height: 12),
            const _FilterHeading('Deadline status'),
            const SizedBox(height: 4),
            for (final status in DeadlineStatus.values)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(status.label),
                value: _statuses.contains(status),
                onChanged: (_) => _toggleStatus(status),
              ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(
                CompetitionFilters(
                  formats: {..._formats},
                  deadlineStatuses: {..._statuses},
                ),
              ),
              child: const Text('Apply Filters'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterHeading extends StatelessWidget {
  const _FilterHeading(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: const TextStyle(
      color: AppColors.ink,
      fontSize: 14,
      fontWeight: FontWeight.w700,
    ),
  );
}

extension on CompetitionFormat {
  String get label => switch (this) {
    CompetitionFormat.online => 'Online',
    CompetitionFormat.hybrid => 'Hybrid',
    CompetitionFormat.offline => 'Offline',
  };
}

extension on DeadlineStatus {
  String get label => switch (this) {
    DeadlineStatus.open => 'Open for registration',
    DeadlineStatus.closingSoon => 'Closing soon (within 7 days)',
    DeadlineStatus.closed => 'Closed',
  };
}
