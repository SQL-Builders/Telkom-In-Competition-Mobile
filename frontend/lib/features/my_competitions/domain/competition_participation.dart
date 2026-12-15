/// Domain models for the My Competitions feature.
library;

import 'competition_timeline_item.dart';
import 'team_preview.dart';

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

/// Level/scope of a competition, shown on the Competition Detail screen.
enum CompetitionLevel { regional, national, international }

/// Display helpers for [CompetitionLevel].
extension CompetitionLevelX on CompetitionLevel {
  /// Human-readable label shown on the detail screen.
  String get label => switch (this) {
    CompetitionLevel.regional => 'Regional',
    CompetitionLevel.national => 'National',
    CompetitionLevel.international => 'International',
  };
}

/// Participation format of a competition, shown on the Competition Detail
/// screen.
enum CompetitionFormat { individual, team }

/// Display helpers for [CompetitionFormat].
extension CompetitionFormatX on CompetitionFormat {
  /// Human-readable label shown on the detail screen.
  String get label => switch (this) {
    CompetitionFormat.individual => 'Individual',
    CompetitionFormat.team => 'Team',
  };
}

/// Organizer-provided registration status of a competition.
///
/// This is the ORGANIZER-provided registration status of the competition
/// itself, distinct from the personal [ParticipationStatus] of the signed-in
/// user shown on the card.
enum RegistrationStatus { open, closed }

/// Display helpers for [RegistrationStatus].
extension RegistrationStatusX on RegistrationStatus {
  /// Human-readable label shown on the detail screen.
  String get label => switch (this) {
    RegistrationStatus.open => 'Open',
    RegistrationStatus.closed => 'Closed',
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
    this.description,
    this.organizer,
    this.teamSize,
    this.prizePool,
    this.prizeDescription,
    this.registrationDeadline,
    this.format,
    this.level,
    this.registrationStatus,
    this.organizerLogoUrl,
    this.organizerDescription,
    this.finalSubmissionDate,
    this.competitionDate,
    this.registrationFee,
    this.registrationMethod,
    this.registrationUrl,
    this.theme,
    this.objectives = const [],
    this.fields = const [],
    this.deliverables = const [],
    this.eligibility = const [],
    this.timeline = const [],
    this.teamPreviews = const [],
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

  /// Competition description paragraph shown on the detail screen; `null` or
  /// empty hides the section.
  final String? description;

  /// Name of the competition organizer, e.g. `Telkom University`; `null` when
  /// unavailable and the line is hidden.
  final String? organizer;

  /// Free-text team size, e.g. `2–3 members`; `null` falls back to
  /// `Individual` when [format] is individual, otherwise `N/A` (Competition
  /// Detail).
  final String? teamSize;

  /// Free-text total prize pool shown on the detail screen, e.g.
  /// `IDR 10,000,000`; `null` when no prize information is available.
  final String? prizePool;

  /// Free-text award breakdown shown on the detail screen; `null` when no
  /// prize information is available.
  final String? prizeDescription;

  /// Registration deadline shown on the detail screen and used to derive the
  /// registration status when [registrationStatus] is `null`; `null` when no
  /// deadline is published.
  final DateTime? registrationDeadline;

  /// Format of the competition; `null` renders `N/A` (Competition Detail).
  final CompetitionFormat? format;

  /// Level/scope of the competition; `null` when unknown, and the line is
  /// hidden.
  final CompetitionLevel? level;

  /// Organizer-provided registration status of the competition.
  ///
  /// When non-null it is the source of truth; otherwise the status is derived
  /// from [registrationDeadline] via [registrationStatusAt].
  final RegistrationStatus? registrationStatus;

  /// Organizer logo URL; `null` or an empty string shows the placeholder on
  /// the Organizer card (§17).
  final String? organizerLogoUrl;

  /// Description of the competition organizer shown on the Organizer card;
  /// `null` falls back to copy applied by the UI (§17).
  final String? organizerDescription;

  /// Final submission date; `null` renders 'Date TBD' (§10).
  final DateTime? finalSubmissionDate;

  /// Competition date; `null` renders 'Date TBD' (§10).
  final DateTime? competitionDate;

  /// Registration fee shown on the Registration Information section, e.g.
  /// 'Free'; `null` when no fee information is available (§18).
  final String? registrationFee;

  /// Official registration method shown on the Registration Information
  /// section; `null` when unavailable (§18).
  final String? registrationMethod;

  /// Official registration link; `null` means the UI never opens it
  /// (display-only).
  final String? registrationUrl;

  /// Theme / challenge of the competition shown in the About section; `null`
  /// when unavailable (§11).
  final String? theme;

  /// Bullet list of objectives shown in the About section; empty hides the
  /// list (§11).
  final List<String> objectives;

  /// Bullet list of competition fields shown in the About section; empty
  /// hides the list (§11). Named `fields` per the spec (§20).
  final List<String> fields;

  /// Bullet list of deliverables shown in the About section; empty hides the
  /// list (§11).
  final List<String> deliverables;

  /// Eligibility and requirements list shown on the detail screen; empty
  /// hides the section (§12).
  final List<String> eligibility;

  /// Important timeline entries shown on the detail screen; empty hides the
  /// section (§13).
  final List<CompetitionTimelineItem> timeline;

  /// Recruiting team previews shown in the Find Your Team section; empty
  /// hides the section (§14).
  final List<TeamPreview> teamPreviews;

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
      description: description,
      organizer: organizer,
      teamSize: teamSize,
      prizePool: prizePool,
      prizeDescription: prizeDescription,
      registrationDeadline: registrationDeadline,
      format: format,
      level: level,
      registrationStatus: registrationStatus,
      organizerLogoUrl: organizerLogoUrl,
      organizerDescription: organizerDescription,
      finalSubmissionDate: finalSubmissionDate,
      competitionDate: competitionDate,
      registrationFee: registrationFee,
      registrationMethod: registrationMethod,
      registrationUrl: registrationUrl,
      theme: theme,
      objectives: objectives,
      fields: fields,
      deliverables: deliverables,
      eligibility: eligibility,
      timeline: timeline,
      teamPreviews: teamPreviews,
      isBookmarked: isBookmarked ?? this.isBookmarked,
    );
  }

  /// Registration status at [now]: the organizer-provided [registrationStatus]
  /// wins when present; otherwise it is derived from [registrationDeadline]
  /// (a deadline still in the future is open). Without either, registration is
  /// treated as closed.
  RegistrationStatus registrationStatusAt(DateTime now) {
    final explicit = registrationStatus;
    if (explicit != null) {
      return explicit;
    }
    final deadline = registrationDeadline;
    if (deadline == null) {
      return RegistrationStatus.closed;
    }
    return deadline.isAfter(now)
        ? RegistrationStatus.open
        : RegistrationStatus.closed;
  }
}
