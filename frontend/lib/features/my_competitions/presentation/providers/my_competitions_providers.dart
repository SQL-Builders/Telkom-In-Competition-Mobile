/// Riverpod providers for the My Competitions feature.
library;

import 'package:app/core/services/auth_session_service.dart';
import 'package:app/features/profile/presentation/providers/profile_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/mock_my_competitions_repository.dart';
import '../../data/my_competitions_repository.dart';
import '../../data/postgrest_my_competitions_repository.dart';
import '../../domain/competition_participation.dart';
import '../../domain/competition_submission.dart';

/// Provides the [MyCompetitionsRepository] used by the feature.
///
/// Deliberately NOT autoDispose: the in-memory mock is stateful (status and
/// bookmark changes) and must survive refreshes.
///
/// In-memory repository until wired to the PostgREST participations endpoint.
/// the backend is ready.
final myCompetitionsRepositoryProvider = Provider<MyCompetitionsRepository>(
  (ref) => AuthSessionService.instance.isInitialized
      ? PostgrestMyCompetitionsRepository()
      : MockMyCompetitionsRepository(),
);

/// Loads and mutates the signed-in user's competition participations.
///
/// All counts and labels derive from this state, so they stay consistent
/// automatically after every mutation.
final myCompetitionsControllerProvider =
    AsyncNotifierProvider<
      MyCompetitionsController,
      List<CompetitionParticipation>
    >(MyCompetitionsController.new);

/// Loads the active Telkom University campus branches managed by Web Admin.
final campusesProvider = FutureProvider.autoDispose<List<String>>((ref) async {
  final repo = ref.watch(myCompetitionsRepositoryProvider);
  if (repo is PostgrestMyCompetitionsRepository) {
    return repo.fetchCampuses();
  }
  return const [
    'Kampus Bandung',
    'Kampus Purwokerto',
    'Kampus Jakarta',
    'Kampus Surabaya',
  ];
});

/// Loads the signed-in student's own submission for [competitionId], if any.
final mySubmissionForCompetitionProvider =
    FutureProvider.autoDispose.family<CompetitionSubmission?, String>((
      ref,
      competitionId,
    ) async {
      ref.watch(authRevisionProvider);
      final repo = ref.watch(myCompetitionsRepositoryProvider);
      if (repo is! PostgrestMyCompetitionsRepository) return null;
      return repo.fetchMySubmission(competitionId);
    });

/// Currently selected status tab on the My Competitions screen.
final selectedStatusTabProvider = StateProvider<ParticipationStatus>(
  (ref) => ParticipationStatus.planned,
);

/// Number of loaded participations with the given [ParticipationStatus].
final participationCountByStatusProvider =
    Provider.family<int, ParticipationStatus>(
      (ref, status) =>
          (ref.watch(myCompetitionsControllerProvider).valueOrNull ?? const [])
              .where((p) => p.status == status)
              .length,
    );

/// Number of competitions considered "active" (see
/// [activeParticipationStatuses]; PRD v1.0 §7.4).
final activeParticipationCountProvider = Provider<int>(
  (ref) => activeParticipationStatuses.fold<int>(
    0,
    (sum, status) =>
        sum + ref.watch(participationCountByStatusProvider(status)),
  ),
);

/// Owns the loaded participation list and exposes the two mutations available
/// on the My Competitions screen: status updates and bookmark toggling.
class MyCompetitionsController
    extends AsyncNotifier<List<CompetitionParticipation>> {
  @override
  Future<List<CompetitionParticipation>> build() {
    ref.watch(authRevisionProvider);
    return ref.watch(myCompetitionsRepositoryProvider).fetchParticipations();
  }

  /// Updates the status of the participation with [participationId] to
  /// [newStatus] and publishes the refreshed list to the UI.
  Future<void> updateStatus(
    String participationId,
    ParticipationStatus newStatus,
  ) async {
    await ref
        .read(myCompetitionsRepositoryProvider)
        .updateStatus(participationId, newStatus);
    final current = state.valueOrNull;
    if (current == null) {
      return;
    }
    state = AsyncData(
      List<CompetitionParticipation>.unmodifiable(
        current.map(
          (p) => p.id == participationId ? p.copyWith(status: newStatus) : p,
        ),
      ),
    );
  }

  /// Adds a newly tracked competition from Explore/Calendar/Bookmarks into
  /// My Competitions if it is not already tracked.
  Future<void> addParticipation(CompetitionParticipation participation) async {
    final current = state.valueOrNull ?? const <CompetitionParticipation>[];
    if (current.any((p) => p.competitionId == participation.competitionId)) {
      return;
    }
    final repo = ref.read(myCompetitionsRepositoryProvider);
    var saved = participation;
    if (repo is PostgrestMyCompetitionsRepository) {
      saved = await repo.addParticipation(participation);
    } else if (repo is MockMyCompetitionsRepository) {
      await repo.addParticipation(participation);
    }
    state = AsyncData(
      List<CompetitionParticipation>.unmodifiable([saved, ...current]),
    );
  }

  /// Submits a competition registration/proposal to PostgREST `/rest/submissions`
  /// and automatically tracks/marks the competition as [ParticipationStatus.registered].
  Future<void> submitRegistration({
    required CompetitionParticipation participation,
    String? teamId,
    required String teamName,
    required String title,
    List<String> teamMembers = const [],
    required String proposalUrl,
    List<String> extraLinks = const [],
    String? repositoryUrl,
    String? figmaUrl,
    String? demoVideoUrl,
    String stage = 'Kampus Bandung',
  }) async {
    final repo = ref.read(myCompetitionsRepositoryProvider);
    if (repo is PostgrestMyCompetitionsRepository) {
      await repo.submitRegistration(
        competitionId: participation.competitionId,
        teamId: teamId,
        teamName: teamName,
        title: title,
        teamMembers: teamMembers,
        proposalUrl: proposalUrl,
        extraLinks: extraLinks,
        repositoryUrl: repositoryUrl,
        figmaUrl: figmaUrl,
        demoVideoUrl: demoVideoUrl,
        stage: stage,
      );
    }

    final current = state.valueOrNull ?? const <CompetitionParticipation>[];
    final existing = current.where(
      (p) => p.competitionId == participation.competitionId,
    );
    if (existing.isEmpty) {
      await addParticipation(
        participation.copyWith(status: ParticipationStatus.registered),
      );
    } else {
      await updateStatus(existing.first.id, ParticipationStatus.registered);
    }
    ref.invalidate(
      mySubmissionForCompetitionProvider(participation.competitionId),
    );
  }

  /// Revises an existing submission marked as `revision` and resets it to `pending`.
  Future<void> reviseSubmission({
    required String competitionId,
    required String submissionId,
    required String teamName,
    required String title,
    List<String> teamMembers = const [],
    required String proposalUrl,
    List<String> extraLinks = const [],
    String? repositoryUrl,
    String? figmaUrl,
    String? demoVideoUrl,
    String stage = 'Kampus Bandung',
  }) async {
    final repo = ref.read(myCompetitionsRepositoryProvider);
    if (repo is PostgrestMyCompetitionsRepository) {
      await repo.reviseSubmission(
        submissionId: submissionId,
        teamName: teamName,
        title: title,
        teamMembers: teamMembers,
        proposalUrl: proposalUrl,
        extraLinks: extraLinks,
        repositoryUrl: repositoryUrl,
        figmaUrl: figmaUrl,
        demoVideoUrl: demoVideoUrl,
        stage: stage,
      );
    }
    ref.invalidate(mySubmissionForCompetitionProvider(competitionId));
  }

  /// Participation ids with an in-flight bookmark toggle; used to ignore
  /// repeat taps while the previous write is still pending.
  final Set<String> _pendingBookmarkIds = <String>{};

  /// Toggles the bookmark flag of the participation with [participationId].
  ///
  /// Optimistic update per PRD v1.0 §9.8: the new state is published
  /// immediately so the change is visible right away; it is reverted when the
  /// repository write fails, after which the error is rethrown so the UI can
  /// show its snackbar. Repeat taps are ignored while a toggle for the same
  /// participation is in flight (per-id in-flight guard). On success the value
  /// is merged into the latest state, so interleaved status changes are
  /// preserved. API sync comes later (PRD v1.0 §13.2 Update Bookmark).
  Future<void> toggleBookmark(String participationId) async {
    if (_pendingBookmarkIds.contains(participationId)) {
      return; // ignore taps while in flight
    }
    final current = state.valueOrNull ?? const <CompetitionParticipation>[];
    final index = current.indexWhere((p) => p.id == participationId);
    if (index == -1) {
      return;
    }
    final previous = current[index].isBookmarked;
    final optimistic = !previous;
    _pendingBookmarkIds.add(participationId);
    _publishBookmark(
      participationId,
      optimistic,
    ); // optimistic: visible immediately (PRD §9.8)
    try {
      await ref
          .read(myCompetitionsRepositoryProvider)
          .setBookmark(participationId, optimistic);
      _publishBookmark(participationId, optimistic); // merge into latest state
    } catch (_) {
      _publishBookmark(participationId, previous); // revert on failure
      rethrow; // UI shows the error snackbar
    } finally {
      _pendingBookmarkIds.remove(participationId);
    }
  }

  /// Publishes [value] as the bookmark flag of the participation with
  /// [participationId] in the latest state, leaving all other entries (and
  /// their possibly interleaved updates) untouched.
  void _publishBookmark(String participationId, bool value) {
    final latest = state.valueOrNull;
    if (latest == null) {
      return;
    }
    state = AsyncData(
      List<CompetitionParticipation>.unmodifiable([
        for (final p in latest)
          if (p.id == participationId) p.copyWith(isBookmarked: value) else p,
      ]),
    );
  }

  /// Re-fetches the participations, showing a loading state while in flight.
  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(myCompetitionsRepositoryProvider).fetchParticipations(),
    );
  }
}
