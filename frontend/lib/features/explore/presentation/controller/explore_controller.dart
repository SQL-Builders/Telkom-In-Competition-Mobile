import 'package:app/core/services/auth_session_service.dart';
import 'package:app/features/profile/presentation/providers/profile_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/competition.dart';
import '../../data/repositories/competition_repository.dart';

const exploreCategories = [
  'All',
  'UI/UX Design',
  'Programming',
  'Business',
  'Data Science',
];

class CompetitionFilters {
  const CompetitionFilters({
    this.formats = const {},
    this.deadlineStatuses = const {},
  });

  final Set<CompetitionFormat> formats;
  final Set<DeadlineStatus> deadlineStatuses;

  bool get isActive => formats.isNotEmpty || deadlineStatuses.isNotEmpty;

  int get activeCount => formats.length + deadlineStatuses.length;

  CompetitionFilters copyWith({
    Set<CompetitionFormat>? formats,
    Set<DeadlineStatus>? deadlineStatuses,
  }) => CompetitionFilters(
    formats: formats ?? this.formats,
    deadlineStatuses: deadlineStatuses ?? this.deadlineStatuses,
  );
}

class ExploreState {
  const ExploreState({
    required this.competitions,
    this.query = '',
    this.category = 'All',
    this.filters = const CompetitionFilters(),
    this.isAscending = true,
    this.bookmarkedIds = const {},
    this.errorMessage,
  });

  final List<Competition> competitions;
  final String query;
  final String category;
  final CompetitionFilters filters;
  final bool isAscending;
  final Set<String> bookmarkedIds;
  final String? errorMessage;

  List<Competition> get visibleCompetitions {
    final normalizedQuery = query.trim().toLowerCase();
    final filtered = competitions.where((competition) {
      final matchesQuery =
          normalizedQuery.isEmpty ||
          [
            competition.title,
            competition.category,
            competition.description,
            ...competition.keywords,
          ].any((field) => field.toLowerCase().contains(normalizedQuery));
      final matchesCategory =
          category == 'All' || competition.category == category;
      final matchesFormat =
          filters.formats.isEmpty ||
          filters.formats.contains(competition.format);
      final matchesStatus =
          filters.deadlineStatuses.isEmpty ||
          filters.deadlineStatuses.contains(competition.deadlineStatus);

      return matchesQuery && matchesCategory && matchesFormat && matchesStatus;
    }).toList();

    filtered.sort((a, b) {
      final comparison = a.deadline.compareTo(b.deadline);
      return isAscending ? comparison : -comparison;
    });
    return filtered;
  }

  bool get hasActiveFilters =>
      query.trim().isNotEmpty || category != 'All' || filters.isActive;

  ExploreState copyWith({
    List<Competition>? competitions,
    String? query,
    String? category,
    CompetitionFilters? filters,
    bool? isAscending,
    Set<String>? bookmarkedIds,
    String? errorMessage,
    bool clearError = false,
  }) => ExploreState(
    competitions: competitions ?? this.competitions,
    query: query ?? this.query,
    category: category ?? this.category,
    filters: filters ?? this.filters,
    isAscending: isAscending ?? this.isAscending,
    bookmarkedIds: bookmarkedIds ?? this.bookmarkedIds,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
  );
}

class ExploreController extends StateNotifier<ExploreState> {
  ExploreController(CompetitionRepository repository)
    : _repository = repository,
      super(
        ExploreState(
          competitions: AuthSessionService.instance.isInitialized
              ? const []
              : repository.getCompetitions(),
        ),
      ) {
    if (AuthSessionService.instance.isInitialized) {
      loadRemote();
    }
  }

  final CompetitionRepository _repository;

  void setQuery(String value) => state = state.copyWith(query: value);

  void setCategory(String value) => state = state.copyWith(category: value);

  void setFilters(CompetitionFilters filters) =>
      state = state.copyWith(filters: filters);

  void toggleSort() => state = state.copyWith(isAscending: !state.isAscending);

  void toggleBookmark(String id) {
    final updated = {...state.bookmarkedIds};
    if (!updated.add(id)) updated.remove(id);
    state = state.copyWith(bookmarkedIds: updated);
  }

  void clearFilters() {
    state = state.copyWith(
      query: '',
      category: 'All',
      filters: const CompetitionFilters(),
      clearError: true,
    );
  }

  Future<void> loadRemote() async {
    try {
      final remote = await _repository.fetchCompetitions();
      if (!mounted) return;
      state = state.copyWith(competitions: remote, clearError: true);
    } catch (_) {
      if (!mounted) return;
      if (state.competitions.isEmpty) {
        state = state.copyWith(
          errorMessage: 'We couldn’t load competitions. Please try again.',
        );
      }
    }
  }

  void reload() {
    if (AuthSessionService.instance.isInitialized) {
      loadRemote();
      return;
    }
    try {
      state = state.copyWith(
        competitions: _repository.getCompetitions(),
        clearError: true,
      );
    } catch (_) {
      state = state.copyWith(
        errorMessage: 'We couldn’t load competitions. Please try again.',
      );
    }
  }
}

final competitionRepositoryProvider = Provider(
  (ref) => const CompetitionRepository(),
);

final exploreControllerProvider =
    StateNotifierProvider<ExploreController, ExploreState>((ref) {
      ref.watch(authRevisionProvider);
      return ExploreController(ref.watch(competitionRepositoryProvider));
    });
