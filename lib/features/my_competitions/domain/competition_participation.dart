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
/// PRD v1.0 §7.4: Active = Planned + Preparing + Registered (Completed is
/// excluded).
const Set<ParticipationStatus> activeParticipationStatuses = {
  ParticipationStatus.planned,
  ParticipationStatus.preparing,
  ParticipationStatus.registered,
};

/// A single competition participation record belonging to the signed-in user.
///
/// Fields follow the participation data requirements of PRD v1.0 §12.1;
/// [startDate] and [endDate] are the competition execution dates (§9.6).
/// The Update Status information card displays [category], [year] and the
/// current [status] from this record (Update Status spec §4).
class CompetitionParticipation {
  /// Creates a participation record.
  const CompetitionParticipation({
    required this.id,
    required this.userId,
    required this.competitionId,
    required this.title,
    required this.status,
    this.posterUrl,
    this.startDate,
    this.endDate,
    this.mode,
    this.category,
    this.year,
    this.isBookmarked = false,
  });

  /// Unique identifier of this participation record.
  final String id;

  /// Identifier of the user this participation belongs to.
  final String userId;

  /// Identifier of the related competition.
  final String competitionId;

  /// Title of the competition, as shown on the card (PRD §12.1).
  final String title;

  /// Competition poster/thumbnail URL.
  ///
  /// `null` or an empty string means the image is unavailable, so the card
  /// falls back to its placeholder (PRD §9.3/§14.5).
  final String? posterUrl;

  /// Current participation status.
  final ParticipationStatus status;

  /// Competition execution start date.
  ///
  /// `null` when the date is unavailable; the card then shows a placeholder
  /// (PRD §9.6).
  final DateTime? startDate;

  /// Competition execution end date (PRD §12.1).
  ///
  /// `null` when no separate end date is available.
  final DateTime? endDate;

  /// Execution mode of the competition; `null` when unknown/not provided.
  final CompetitionMode? mode;

  /// Category of the competition, shown on the Update Status information
  /// card. `null` means unavailable; the card then hides the line.
  final String? category;

  /// Year of the competition, shown on the Update Status information card.
  /// `null` means unavailable; the card then hides the line.
  final int? year;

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
      title: title,
      posterUrl: posterUrl,
      status: status ?? this.status,
      startDate: startDate,
      endDate: endDate,
      mode: mode,
      category: category,
      year: year,
      isBookmarked: isBookmarked ?? this.isBookmarked,
    );
  }
}
