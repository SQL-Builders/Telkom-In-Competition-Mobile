/// TEMPORARY in-memory mock for My Competitions UI development.
///
/// This is NOT an API integration (PRD §14): it exists only so the UI can be
/// built and demoed before the backend contract is available. Replace it with a
/// Supabase/API-backed implementation when the backend is ready (see
/// `myCompetitionsRepositoryProvider` in the presentation layer).
library;

import '../domain/competition_participation.dart';
import 'my_competitions_repository.dart';

/// Temporary in-memory implementation of [MyCompetitionsRepository].
///
/// NOT an API integration (PRD §14) — this mock only serves UI development
/// against a stable contract. Replace with a Supabase/API-backed
/// implementation once the backend contract is available.
///
/// It seeds exactly one participation per [ParticipationStatus] (so the active
/// count is 3 and every status tab shows one card) and simulates network
/// latency so loading states can be exercised.
class MockMyCompetitionsRepository implements MyCompetitionsRepository {
  /// Creates a mock repository.
  ///
  /// [latency] is the simulated network delay applied to fetches;
  /// [mutationLatency] is the shorter delay applied to status and bookmark
  /// mutations so the demo feels snappy; set [throwOnFetch] to `true` to make
  /// [fetchParticipations] fail so the UI error state can be exercised.
  MockMyCompetitionsRepository({
    this.latency = const Duration(milliseconds: 800),
    this.mutationLatency = const Duration(milliseconds: 250),
    this.throwOnFetch = false,
  }) : _participations = _buildSeedParticipations();

  /// Simulated network latency applied to fetches.
  final Duration latency;

  /// Simulated network latency applied to status and bookmark mutations.
  final Duration mutationLatency;

  /// When `true`, [fetchParticipations] throws instead of returning data.
  final bool throwOnFetch;

  /// Mutable in-memory store, keyed by participation id.
  ///
  /// Map literals are `LinkedHashMap`s at runtime, so the seed insertion order
  /// stays stable across fetches.
  final Map<String, CompetitionParticipation> _participations;

  @override
  Future<List<CompetitionParticipation>> fetchParticipations() async {
    await Future<void>.delayed(latency);
    if (throwOnFetch) {
      throw Exception('Simulated fetch failure');
    }
    return List<CompetitionParticipation>.unmodifiable(_participations.values);
  }

  @override
  Future<void> updateStatus(
    String participationId,
    ParticipationStatus newStatus,
  ) async {
    await Future<void>.delayed(mutationLatency);
    final participation = _participations[participationId];
    if (participation == null) {
      // Unknown ids are silently ignored; mock actions never crash the UI.
      return;
    }
    _participations[participationId] = participation.copyWith(
      status: newStatus,
    );
  }

  @override
  Future<void> setBookmark(String participationId, bool bookmarked) async {
    await Future<void>.delayed(mutationLatency);
    final participation = _participations[participationId];
    if (participation == null) {
      // Unknown ids are silently ignored; mock actions never crash the UI.
      return;
    }
    _participations[participationId] = participation.copyWith(
      isBookmarked: bookmarked,
    );
  }

  /// Builds a fresh seed map in a stable insertion order.
  ///
  /// `posterUrl` is intentionally left `null` for every seed so the UI's
  /// poster-placeholder path is exercised. Dates assume "today" is
  /// 2026-10-27: planned/preparing/registered are in the future and completed
  /// is in the past.
  static Map<String, CompetitionParticipation> _buildSeedParticipations() {
    return <String, CompetitionParticipation>{
      // Planned — future competition; the only bookmarked seed.
      'participation-1': CompetitionParticipation(
        id: 'participation-1',
        userId: 'mock-user-1',
        competitionId: 'competition-1',
        competitionName: 'GEMASTIK XIX 2026',
        status: ParticipationStatus.planned,
        date: DateTime(2026, 11, 15),
        mode: CompetitionMode.online,
        isBookmarked: true,
      ),
      // Preparing — future competition.
      'participation-2': CompetitionParticipation(
        id: 'participation-2',
        userId: 'mock-user-1',
        competitionId: 'competition-2',
        competitionName: 'Telkom University Innovation Challenge',
        status: ParticipationStatus.preparing,
        date: DateTime(2026, 12, 5),
        mode: CompetitionMode.offline,
      ),
      // Registered — future competition.
      'participation-3': CompetitionParticipation(
        id: 'participation-3',
        userId: 'mock-user-1',
        competitionId: 'competition-3',
        competitionName: 'Indonesia Android Kejar — National Round',
        status: ParticipationStatus.registered,
        date: DateTime(2027, 1, 20),
        mode: CompetitionMode.hybrid,
      ),
      // Completed — past competition. Its `mode` is intentionally `null` so
      // the card's "mode if available" rendering path is exercised (PRD §7.6
      // E requires the mode to be shown only when available).
      'participation-4': CompetitionParticipation(
        id: 'participation-4',
        userId: 'mock-user-1',
        competitionId: 'competition-4',
        competitionName: 'PKM-KC 2026',
        status: ParticipationStatus.completed,
        date: DateTime(2026, 8, 10),
      ),
    };
  }
}
