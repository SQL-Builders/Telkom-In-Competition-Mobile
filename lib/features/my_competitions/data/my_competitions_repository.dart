import '../domain/competition_participation.dart';

/// Abstraction over the My Competitions data source.
///
/// The presentation layer depends only on this interface. Per PRD §13.3 the
/// current implementation must not fake API endpoints: a repository/service
/// layer backed by dummy data stands in until the endpoint contract is
/// confirmed. The real implementation must meet the REST requirements of PRD
/// §13.2 (get list / update status / update bookmark / auth token) and can then
/// replace the dummy without any UI changes.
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
