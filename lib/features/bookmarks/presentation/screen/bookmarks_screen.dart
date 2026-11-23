import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/explore/data/models/competition.dart';
import 'package:app/features/explore/presentation/controller/explore_controller.dart';
import 'package:app/features/explore/presentation/widgets/competition_card.dart';
import 'package:app/features/my_competitions/domain/competition_participation.dart'
    hide CompetitionFormat;
import 'package:app/features/my_competitions/presentation/providers/my_competitions_providers.dart';
import 'package:app/features/my_competitions/presentation/utils/my_competitions_formatters.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_error_state.dart';
import 'package:app/features/my_competitions/presentation/widgets/status_badge.dart';
import 'package:app/shared/widgets/skeleton_shimmer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class BookmarksScreen extends ConsumerStatefulWidget {
  const BookmarksScreen({super.key});

  @override
  ConsumerState<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends ConsumerState<BookmarksScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _selectedCategory = 'All';
  bool _isRefreshing = false;

  Future<void> _handleRefresh() async {
    setState(() => _isRefreshing = true);
    try {
      await Future.wait([
        ref.read(myCompetitionsControllerProvider.notifier).refresh(),
        Future<void>.delayed(const Duration(milliseconds: 350)),
      ]);
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  static const List<String> _categories = [
    'All',
    'UI/UX Design',
    'Software Development',
    'Programming',
    'Innovation',
    'Business',
    'Data Science',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedCategory = 'All';
    });
  }

  @override
  Widget build(BuildContext context) {
    final asyncParticipations = ref.watch(myCompetitionsControllerProvider);
    final exploreState = ref.watch(exploreControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: asyncParticipations.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
          error: (error, stackTrace) => CompetitionErrorState(
            onRetry: () =>
                ref.read(myCompetitionsControllerProvider.notifier).refresh(),
          ),
          data: (participations) {
            final savedItems = _buildSavedItems(participations, exploreState);
            final filteredItems = _filterItems(savedItems);

            return RefreshIndicator(
              onRefresh: _handleRefresh,
              child: _isRefreshing
                  ? const CompetitionCardSkeletonList()
                  : CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                SliverToBoxAdapter(
                  child: ColoredBox(
                    color: AppColors.surface,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _BookmarksHeader(totalCount: savedItems.length),
                          const SizedBox(height: 18),
                          _BookmarksSearchBar(
                            controller: _searchController,
                            onChanged: (value) {
                              setState(() {
                                _query = value;
                              });
                            },
                            onClear: () {
                              _searchController.clear();
                              setState(() {
                                _query = '';
                              });
                            },
                          ),
                          const SizedBox(height: 14),
                          _BookmarksCategoryChips(
                            categories: _categories,
                            selectedCategory: _selectedCategory,
                            onSelected: (category) {
                              setState(() {
                                _selectedCategory = category;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (savedItems.isEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                    sliver: SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptyBookmarksState(
                        icon: Icons.bookmark_border_rounded,
                        title: 'No saved competitions yet',
                        message:
                            'Bookmark competitions from Home, Explore, or My Competitions to access them quickly here.',
                        actionLabel: 'Explore Competitions',
                        onAction: () => context.go('/explore'),
                      ),
                    ),
                  )
                else if (filteredItems.isEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                    sliver: SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptyBookmarksState(
                        icon: Icons.search_off_rounded,
                        title: 'No matching bookmarks',
                        message:
                            'Try another keyword or reset the category filter.',
                        actionLabel: 'Reset filters',
                        onAction: _clearFilters,
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                    sliver: SliverList.separated(
                      itemCount: filteredItems.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = filteredItems[index];
                        return CompetitionCard(
                          competition: item.competition,
                          isBookmarked: true,
                          statusBadge: item.participation != null
                              ? StatusBadge(status: item.participation!.status)
                              : null,
                          dateLabel: item.dateLabel,
                          showFormatMeta: item.showFormatMeta,
                          showPosterYear: item.showPosterYear,
                          onBookmark: () => _handleRemoveBookmark(item),
                          onTap: () => _handleOpenDetail(item),
                        );
                      },
                    ),
                  ),
              ],
              ),
            );
          },
        ),
      ),
    );
  }

  List<_SavedCompetitionItem> _buildSavedItems(
    List<CompetitionParticipation> participations,
    ExploreState exploreState,
  ) {
    final items = <_SavedCompetitionItem>[];
    final seenTitles = <String>{};

    for (final participation in participations) {
      if (!participation.isBookmarked) continue;
      seenTitles.add(participation.title.toLowerCase());
      items.add(_SavedCompetitionItem.fromParticipation(participation));
    }

    for (final competition in exploreState.competitions) {
      if (!exploreState.bookmarkedIds.contains(competition.id)) continue;
      if (seenTitles.contains(competition.title.toLowerCase())) continue;
      items.add(_SavedCompetitionItem.fromExplore(competition));
    }

    return items;
  }

  List<_SavedCompetitionItem> _filterItems(List<_SavedCompetitionItem> items) {
    final normalizedQuery = _query.trim().toLowerCase();
    return items.where((item) {
      final matchesCategory =
          _selectedCategory == 'All' ||
          item.competition.category.toLowerCase() ==
              _selectedCategory.toLowerCase();
      final matchesQuery =
          normalizedQuery.isEmpty ||
          item.competition.title.toLowerCase().contains(normalizedQuery) ||
          item.competition.category.toLowerCase().contains(normalizedQuery) ||
          item.competition.description.toLowerCase().contains(normalizedQuery);
      return matchesCategory && matchesQuery;
    }).toList(growable: false);
  }

  Future<void> _handleRemoveBookmark(_SavedCompetitionItem item) async {
    final messenger = ScaffoldMessenger.of(context);
    final participation = item.participation;

    if (participation != null) {
      try {
        await ref
            .read(myCompetitionsControllerProvider.notifier)
            .toggleBookmark(participation.id);
      } catch (_) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Could not update bookmark. Please try again.'),
          ),
        );
      }
      return;
    }

    ref
        .read(exploreControllerProvider.notifier)
        .toggleBookmark(item.competition.id);
  }

  void _handleOpenDetail(_SavedCompetitionItem item) {
    final participation = item.participation;
    if (participation != null) {
      context.push(
        '/my-competitions/${Uri.encodeComponent(participation.competitionId)}',
      );
      return;
    }

    // Match by category or fallback to competition-1 if opened from Explore
    final participations =
        ref.read(myCompetitionsControllerProvider).valueOrNull ?? const [];
    for (final candidate in participations) {
      if (candidate.category?.toLowerCase() ==
          item.competition.category.toLowerCase()) {
        context.push(
          '/my-competitions/${Uri.encodeComponent(candidate.competitionId)}',
        );
        return;
      }
    }

    if (participations.isNotEmpty) {
      context.push(
        '/my-competitions/${Uri.encodeComponent(participations.first.competitionId)}',
      );
    }
  }
}

class _SavedCompetitionItem {
  const _SavedCompetitionItem({
    required this.competition,
    this.participation,
    this.dateLabel,
    this.showFormatMeta = true,
    this.showPosterYear = true,
  });

  factory _SavedCompetitionItem.fromParticipation(
    CompetitionParticipation participation,
  ) {
    final hasKnownDate =
        participation.registrationDeadline != null ||
        participation.competitionDate != null ||
        participation.startDate != null ||
        participation.endDate != null;

    return _SavedCompetitionItem(
      participation: participation,
      competition: Competition(
        id: participation.competitionId,
        title: participation.title,
        category: participation.category ?? '',
        description: participation.description ?? '',
        keywords: const <String>[],
        deadline:
            participation.registrationDeadline ??
            participation.competitionDate ??
            participation.startDate ??
            participation.endDate ??
            DateTime(2000, 1, 1),
        format: switch (participation.mode) {
          CompetitionMode.online => CompetitionFormat.online,
          CompetitionMode.offline => CompetitionFormat.offline,
          CompetitionMode.hybrid => CompetitionFormat.hybrid,
          null => CompetitionFormat.online,
        },
        posterUrl: participation.posterUrl,
      ),
      dateLabel: formatCompetitionDateRange(
        participation.startDate,
        participation.endDate,
      ),
      showFormatMeta: participation.mode != null,
      showPosterYear: hasKnownDate,
    );
  }

  factory _SavedCompetitionItem.fromExplore(Competition competition) {
    return _SavedCompetitionItem(competition: competition);
  }

  final Competition competition;
  final CompetitionParticipation? participation;
  final String? dateLabel;
  final bool showFormatMeta;
  final bool showPosterYear;
}

class _BookmarksHeader extends StatelessWidget {
  const _BookmarksHeader({required this.totalCount});

  final int totalCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/home');
              }
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 17,
                color: AppColors.ink,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Saved Competitions',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                  letterSpacing: -0.4,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Your bookmarked opportunities',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.bookmark_rounded,
                size: 13,
                color: AppColors.primary,
              ),
              const SizedBox(width: 4),
              Text(
                '$totalCount Saved',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BookmarksSearchBar extends StatelessWidget {
  const _BookmarksSearchBar({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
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
        padding: const EdgeInsets.fromLTRB(14, 4, 8, 4),
        child: Row(
          children: [
            const Icon(Icons.search_rounded, color: AppColors.muted, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                style: const TextStyle(fontSize: 14, color: AppColors.ink),
                decoration: const InputDecoration(
                  hintText: 'Search saved competitions...',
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
          ],
        ),
      ),
    );
  }
}

class _BookmarksCategoryChips extends StatelessWidget {
  const _BookmarksCategoryChips({
    required this.categories,
    required this.selectedCategory,
    required this.onSelected,
  });

  final List<String> categories;
  final String selectedCategory;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = selectedCategory == category;
          return ChoiceChip(
            label: Text(category),
            selected: isSelected,
            showCheckmark: false,
            onSelected: (_) => onSelected(category),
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

class _EmptyBookmarksState extends StatelessWidget {
  const _EmptyBookmarksState({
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
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, size: 28, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                height: 1.45,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onAction,
              child: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}
