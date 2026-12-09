/// TEMPORARY in-memory mock for My Competitions UI development.
///
/// Dummy data mengikuti contoh PRD §12.2 (bukan data aktual); TEMPORARY until
/// REST integration (PRD §13.3). This is NOT an API integration: it exists
/// only so the UI can be built and demoed before the backend endpoint contract
/// is available. Replace it with a PostgREST/API-backed implementation when the
/// backend is ready (see `myCompetitionsRepositoryProvider` in the presentation
/// layer).
library;

import '../domain/competition_participation.dart';
import '../domain/competition_timeline_item.dart';
import '../domain/team_preview.dart';
import 'my_competitions_repository.dart';

/// Temporary in-memory implementation of [MyCompetitionsRepository].
///
/// Dummy data mengikuti contoh PRD §12.2 (bukan data aktual); TEMPORARY until
/// REST integration (PRD §13.3). Replace with a PostgREST/API-backed
/// implementation once the backend endpoint contract is available.
///
/// It seeds the PRD §12.2 example rows plus one added Completed row (so the
/// active count is 3 and every status tab shows one card) and simulates
/// network latency so loading states can be exercised. The detail fields
/// (description, organizer, team/prize/registration metadata) were added so
/// the Competition Detail screen has realistic dummy data.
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

  Future<void> addParticipation(CompetitionParticipation participation) async {
    await Future<void>.delayed(mutationLatency);
    _participations.putIfAbsent(participation.id, () => participation);
  }

  /// Builds a fresh seed map in a stable insertion order.
  ///
  /// Dummy data mengikuti contoh PRD §12.2 (bukan data aktual); TEMPORARY until
  /// REST integration (PRD §13.3). `posterUrl` is intentionally `''` for every
  /// seed so the UI's poster-placeholder path is exercised; `startDate` and
  /// `endDate` carry the competition execution dates. The added Completed row
  /// keeps every status tab populated. `category`/`year` were added so the
  /// Update Status information card has data to display. The detail fields
  /// (description, organizer, team/prize/registration metadata) were added so
  /// the Competition Detail screen has realistic dummy data. The detail-v2
  /// fields (dates, fees, about/eligibility/timeline/team previews) were added
  /// so the Competition Detail v2 sections have data (dummy data — prototype
  /// only).
  static Map<String, CompetitionParticipation> _buildSeedParticipations() {
    return <String, CompetitionParticipation>{
      // Planned.
      'participation-1': CompetitionParticipation(
        id: 'participation-1',
        userId: 'mock-user-1',
        competitionId: 'competition-1',
        title: 'National UI/UX Design Competition',
        status: ParticipationStatus.planned,
        posterUrl: '',
        startDate: DateTime(2026, 11, 10),
        endDate: DateTime(2026, 11, 12),
        mode: CompetitionMode.online,
        category: 'UI/UX Design',
        year: 2026,
        description: 'Dummy competition data for prototype demonstration.',
        organizer: 'Telkom University',
        teamSize: '2–3 members',
        registrationDeadline: DateTime(2026, 3, 28),
        format: CompetitionFormat.team,
        level: CompetitionLevel.national,
        finalSubmissionDate: DateTime(2026, 4, 18),
        competitionDate: DateTime(2026, 4, 25),
        registrationFee: 'Free',
        theme: 'Inclusive digital competition experiences',
        objectives: [
          'Understand a defined user problem.',
          'Create an accessible mobile experience.',
        ],
        fields: ['Product design.', 'User research.', 'Interaction design.'],
        deliverables: [
          'Research summary.',
          'Interactive prototype.',
          'Presentation deck.',
        ],
        eligibility: [
          'Active university student in Indonesia.',
          'Team of 2–3 participants.',
          'Original, unpublished concept.',
        ],
        timeline: [
          CompetitionTimelineItem(
            title: 'Registration Opens',
            date: DateTime(2026, 3, 1),
          ),
          CompetitionTimelineItem(
            title: 'Registration Closes',
            date: DateTime(2026, 3, 28),
            description: 'Team data must be complete.',
          ),
          CompetitionTimelineItem(
            title: 'Technical Briefing',
            date: DateTime(2026, 4, 2),
          ),
          CompetitionTimelineItem(
            title: 'Final Presentation',
            date: DateTime(2026, 4, 25),
          ),
        ],
        teamPreviews: [
          TeamPreview(
            name: 'Team Aurora',
            leaderName: 'Nadia A.',
            description:
                'A simpler mobile journey for discovering student '
                'competitions.',
            skills: ['Flutter', 'User Research'],
            memberCount: 2,
            maxMembers: 3,
            needs: 'Flutter Developer',
          ),
          TeamPreview(
            name: 'Nexus Studio',
            leaderName: 'Raka P.',
            description:
                'An accessible dashboard for first-time competition '
                'participants.',
            skills: ['UI Design', 'Presentation'],
            memberCount: 3,
            maxMembers: 3,
          ),
        ],
        isBookmarked: false,
      ),
      // Preparing — the bookmarked example row (PRD §12.2).
      'participation-2': CompetitionParticipation(
        id: 'participation-2',
        userId: 'mock-user-1',
        competitionId: 'competition-2',
        title: 'Software Development Competition',
        status: ParticipationStatus.preparing,
        posterUrl: '',
        startDate: DateTime(2026, 11, 20),
        endDate: DateTime(2026, 11, 22),
        mode: CompetitionMode.offline,
        category: 'Software Development',
        year: 2026,
        description: 'Dummy competition data for prototype demonstration.',
        organizer: 'Telkom University',
        teamSize: '3–5 members',
        prizePool: 'IDR 10,000,000',
        prizeDescription:
            '1st place IDR 5,000,000 • 2nd place IDR 3,000,000 • '
            '3rd place IDR 2,000,000',
        registrationDeadline: DateTime(2026, 11, 15),
        format: CompetitionFormat.team,
        level: CompetitionLevel.national,
        finalSubmissionDate: DateTime(2026, 11, 10),
        competitionDate: DateTime(2026, 11, 20),
        registrationFee: 'IDR 150,000',
        objectives: ['Deliver a working software product.'],
        deliverables: ['Source code.', 'Demo video.'],
        eligibility: ['Team of 3–5 participants.'],
        timeline: [
          CompetitionTimelineItem(
            title: 'Registration Opens',
            date: DateTime(2026, 9, 1),
          ),
          CompetitionTimelineItem(
            title: 'Registration Closes',
            date: DateTime(2026, 11, 15),
          ),
          CompetitionTimelineItem(
            title: 'Technical Briefing',
            date: DateTime(2026, 11, 18),
          ),
          CompetitionTimelineItem(
            title: 'Final Presentation',
            date: DateTime(2026, 11, 20),
          ),
        ],
        isBookmarked: true,
      ),
      // Registered.
      'participation-3': CompetitionParticipation(
        id: 'participation-3',
        userId: 'mock-user-1',
        competitionId: 'competition-3',
        title: 'National Innovation Challenge',
        status: ParticipationStatus.registered,
        posterUrl: '',
        startDate: DateTime(2026, 10, 15),
        endDate: DateTime(2026, 10, 17),
        mode: CompetitionMode.hybrid,
        category: 'Innovation',
        year: 2026,
        description: 'Dummy competition data for prototype demonstration.',
        organizer: 'Telkom University',
        prizePool: 'IDR 25,000,000',
        prizeDescription:
            '1st place IDR 15,000,000 • 2nd place IDR 6,000,000 • '
            '3rd place IDR 4,000,000',
        registrationDeadline: DateTime(2026, 9, 30),
        format: CompetitionFormat.individual,
        level: CompetitionLevel.international,
        finalSubmissionDate: DateTime(2026, 9, 20),
        competitionDate: DateTime(2026, 10, 15),
        registrationFee: 'Free',
        registrationMethod: 'University nomination',
        theme: 'Sustainable innovation',
        fields: ['Engineering.', 'Business.'],
        eligibility: ['Open to all undergraduate students.'],
        timeline: [
          CompetitionTimelineItem(
            title: 'Registration Closes',
            date: DateTime(2026, 9, 30),
          ),
          CompetitionTimelineItem(
            title: 'Final Presentation',
            date: DateTime(2026, 10, 15),
          ),
        ],
        isBookmarked: false,
      ),
      // Completed — added on top of the PRD §12.2 example rows so the
      // Completed tab is populated too.
      'participation-4': CompetitionParticipation(
        id: 'participation-4',
        userId: 'mock-user-1',
        competitionId: 'competition-4',
        title: 'National Data Science Competition',
        status: ParticipationStatus.completed,
        posterUrl: '',
        startDate: DateTime(2026, 9, 5),
        endDate: DateTime(2026, 9, 7),
        mode: CompetitionMode.offline,
        category: 'Data Science',
        year: 2026,
        organizer: 'Telkom University',
        teamSize: '2 members',
        registrationDeadline: DateTime(2026, 8, 10),
        format: CompetitionFormat.team,
        level: CompetitionLevel.national,
        finalSubmissionDate: DateTime(2026, 8, 1),
        competitionDate: DateTime(2026, 9, 5),
        registrationFee: 'Free',
        fields: ['Data science.'],
        isBookmarked: false,
      ),
    };
  }
}
