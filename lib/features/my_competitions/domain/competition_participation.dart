/// Domain models for the My Competitions feature.
library;

/// Participation status of a competition a user is tracking.
enum ParticipationStatus { planned, preparing, registered, completed }

/// Display helpers for [ParticipationStatus].
extension ParticipationStatusX on ParticipationStatus {
  /// Human-readable label shown on status tabs and badges.
  String get label => switch (this) {
    ParticipationStatus.planned => 'Planned',
    ParticipationStatus.preparing => 'Preparing',
    ParticipationStatus.registered => 'Registered',
    ParticipationStatus.completed => 'Completed',
  };
}

/// Execution mode of a competition.
enum CompetitionMode { online, offline, hybrid }

/// Display helpers for [CompetitionMode].
extension CompetitionModeX on CompetitionMode {
  /// Human-readable label shown on the competition card.
  String get label => switch (this) {
    CompetitionMode.online => 'Online',
    CompetitionMode.offline => 'Offline',
    CompetitionMode.hybrid => 'Hybrid',
  };
}

/// Statuses counted as "active competitions".
///
/// PROVISIONAL (PRD §15 Q5 open) — statuses counted as "active competitions".
const Set<ParticipationStatus> activeParticipationStatuses = {
  ParticipationStatus.planned,
  ParticipationStatus.preparing,
  ParticipationStatus.registered,
};

/// A single competition participation record belonging to the signed-in user.
///
/// Mirrors the "Data Requirements" table of the My Competitions screen (PRD
/// §10).
class CompetitionParticipation {
  /// Creates a participation record.
  const CompetitionParticipation({
    required this.id,
    required this.userId,
    required this.competitionId,
    required this.competitionName,
    this.posterUrl,
    required this.status,
    required this.date,
    this.mode,
    this.isBookmarked = false,
  });

  /// Unique identifier of this participation record.
  final String id;

  /// Identifier of the user this participation belongs to.
  final String userId;

  /// Identifier of the related competition.
  final String competitionId;

  /// Name of the competition, as shown on the card.
  final String competitionName;

  /// Competition poster/thumbnail URL; `null` when no poster is available.
  final String? posterUrl;

  /// Current participation status.
  final ParticipationStatus status;

  /// Competition execution date.
  ///
  /// PROVISIONAL (PRD §15 Q6 — display-date rule open): this is the
  /// competition execution date; whether the card should display the execution
  /// date or the registration deadline is still to be confirmed.
  final DateTime date;

  /// Execution mode of the competition; `null` when unknown/not provided.
  final CompetitionMode? mode;

  /// Whether the user bookmarked this competition.
  final bool isBookmarked;

  /// Returns a copy with the fields that are mutable on this screen replaced.
  CompetitionParticipation copyWith({
    ParticipationStatus? status,
    bool? isBookmarked,
  }) {
    return CompetitionParticipation(
      id: id,
      userId: userId,
      competitionId: competitionId,
      competitionName: competitionName,
      posterUrl: posterUrl,
      status: status ?? this.status,
      date: date,
      mode: mode,
      isBookmarked: isBookmarked ?? this.isBookmarked,
    );
  }
}
