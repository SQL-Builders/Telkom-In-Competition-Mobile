import '../domain/competition_participation.dart';

/// Abstraction over the My Competitions data source.
///
/// The presentation layer depends only on this interface, so the temporary
/// in-memory mock can later be replaced by a Supabase/API-backed implementation
/// without any UI changes (PRD §14).
abstract class MyCompetitionsRepository {
  /// Loads the competition participations of the signed-in user.
  Future<List<CompetitionParticipation>> fetchParticipations();

  /// Updates the status of the participation with [participationId] to
  /// [newStatus].
  Future<void> updateStatus(
    String participationId,
    ParticipationStatus newStatus,
  );

  /// Sets the bookmark flag of the participation with [participationId] to
  /// [bookmarked].
  Future<void> setBookmark(String participationId, bool bookmarked);
}
