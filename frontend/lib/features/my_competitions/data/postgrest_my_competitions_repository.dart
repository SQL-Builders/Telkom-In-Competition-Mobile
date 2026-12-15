import 'dart:convert';

import 'package:app/core/config/api_config.dart';
import 'package:app/core/services/auth_session_service.dart';

import '../domain/competition_participation.dart';
import '../domain/competition_submission.dart';
import '../domain/competition_timeline_item.dart';
import 'my_competitions_repository.dart';

class PostgrestMyCompetitionsRepository implements MyCompetitionsRepository {
  PostgrestMyCompetitionsRepository({AuthSessionService? authService})
    : _authOverride = authService;

  final AuthSessionService? _authOverride;

  AuthSessionService get _auth => _authOverride ?? AuthSessionService.instance;

  @override
  Future<List<CompetitionParticipation>> fetchParticipations() async {
    if (!_auth.isInitialized || !_auth.hasActiveSession) return const [];

    final response = await _auth.authorizedRequest(
      method: 'GET',
      uri: ApiConfig.restUri('/participations', {
        'select':
            'id,user_id,competition_id,status,is_bookmarked,notes,updated_at,competitions(*)',
        'order': 'updated_at.desc',
      }),
    );
    _ensureSuccess(
      response.statusCode,
      response.body,
      'Failed to load participations.',
    );

    final decoded = jsonDecode(response.body);
    if (decoded is! List) return const [];

    return decoded
        .whereType<Map<String, dynamic>>()
        .map(_fromRow)
        .toList(growable: false);
  }

  @override
  Future<void> updateStatus(
    String participationId,
    ParticipationStatus newStatus,
  ) async {
    if (!_auth.isInitialized || !_auth.hasActiveSession) return;

    final response = await _auth.authorizedRequest(
      method: 'PATCH',
      uri: ApiConfig.restUri('/participations', {'id': 'eq.$participationId'}),
      body: {'status': newStatus.name},
    );
    _ensureSuccess(
      response.statusCode,
      response.body,
      'Failed to update status.',
    );
  }

  @override
  Future<void> setBookmark(String participationId, bool bookmarked) async {
    if (!_auth.isInitialized || !_auth.hasActiveSession) return;

    final response = await _auth.authorizedRequest(
      method: 'PATCH',
      uri: ApiConfig.restUri('/participations', {'id': 'eq.$participationId'}),
      body: {'is_bookmarked': bookmarked},
    );
    _ensureSuccess(
      response.statusCode,
      response.body,
      'Failed to update bookmark.',
    );
  }

  Future<CompetitionParticipation> addParticipation(
    CompetitionParticipation participation,
  ) async {
    final userId = _auth.currentUserId;
    if (!_auth.isInitialized || userId == null) return participation;

    final response = await _auth.authorizedRequest(
      method: 'POST',
      uri: ApiConfig.restUri('/participations', {
        'on_conflict': 'user_id,competition_id',
        'select':
            'id,user_id,competition_id,status,is_bookmarked,notes,updated_at,competitions(*)',
      }),
      headers: const {'Prefer': 'return=representation,resolution=merge-duplicates'},
      body: {
        'user_id': userId,
        'competition_id': participation.competitionId,
        'status': participation.status.name,
        'is_bookmarked': participation.isBookmarked,
      },
    );
    _ensureSuccess(
      response.statusCode,
      response.body,
      'Failed to track competition.',
    );

    final decoded = jsonDecode(response.body);
    if (decoded is List &&
        decoded.isNotEmpty &&
        decoded.first is Map<String, dynamic>) {
      return _fromRow(decoded.first as Map<String, dynamic>);
    }
    return participation;
  }

  Future<void> submitRegistration({
    required String competitionId,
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
    final userId = _auth.currentUserId;
    if (!_auth.isInitialized || userId == null) {
      throw Exception('Please sign in to register for this competition.');
    }

    String? cleanOptional(String? raw) {
      final t = raw?.trim() ?? '';
      return t.isEmpty ? null : t;
    }

    final cleanedLinks = extraLinks
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .take(3)
        .toList();

    final response = await _auth.authorizedRequest(
      method: 'POST',
      uri: ApiConfig.restUri('/submissions'),
      headers: const {'Prefer': 'return=representation'},
      body: {
        'competition_id': competitionId,
        if (teamId != null && teamId.isNotEmpty) 'team_id': teamId,
        'user_id': userId,
        'team_name': teamName.trim(),
        'team_members': teamMembers
            .map((m) => m.trim())
            .where((m) => m.isNotEmpty)
            .toList(),
        'student_name': 'Student',
        'student_email': '',
        'title': title.trim(),
        'proposal_url': proposalUrl.trim(),
        'extra_links': cleanedLinks,
        'repository_url': cleanOptional(repositoryUrl),
        'figma_url': cleanOptional(figmaUrl),
        'demo_video_url': cleanOptional(demoVideoUrl),
        'stage': stage,
      },
    );

    if (response.statusCode == 409) {
      throw Exception(
        'You have already submitted a registration for this competition.',
      );
    }
    _ensureSuccess(
      response.statusCode,
      response.body,
      'Failed to submit competition registration.',
    );
  }

  Future<CompetitionSubmission?> fetchMySubmission(String competitionId) async {
    if (!_auth.isInitialized || !_auth.hasActiveSession) return null;

    final response = await _auth.authorizedRequest(
      method: 'GET',
      uri: ApiConfig.restUri('/submissions', {
        'competition_id': 'eq.$competitionId',
        'select': '*',
        'limit': '1',
      }),
    );
    _ensureSuccess(
      response.statusCode,
      response.body,
      'Failed to load submission status.',
    );

    final decoded = jsonDecode(response.body);
    if (decoded is List &&
        decoded.isNotEmpty &&
        decoded.first is Map<String, dynamic>) {
      return CompetitionSubmission.fromMap(
        decoded.first as Map<String, dynamic>,
      );
    }
    return null;
  }

  Future<void> reviseSubmission({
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
    if (!_auth.isInitialized || !_auth.hasActiveSession) {
      throw Exception('Please sign in to revise your submission.');
    }

    String? cleanOptional(String? raw) {
      final t = raw?.trim() ?? '';
      return t.isEmpty ? null : t;
    }

    final cleanedLinks = extraLinks
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .take(3)
        .toList();

    final response = await _auth.authorizedRequest(
      method: 'PATCH',
      uri: ApiConfig.restUri('/submissions', {'id': 'eq.$submissionId'}),
      headers: const {'Prefer': 'return=representation'},
      body: {
        'team_name': teamName.trim(),
        'team_members': teamMembers
            .map((m) => m.trim())
            .where((m) => m.isNotEmpty)
            .toList(),
        'title': title.trim(),
        'proposal_url': proposalUrl.trim(),
        'extra_links': cleanedLinks,
        'repository_url': cleanOptional(repositoryUrl),
        'figma_url': cleanOptional(figmaUrl),
        'demo_video_url': cleanOptional(demoVideoUrl),
        'stage': stage,
      },
    );
    _ensureSuccess(
      response.statusCode,
      response.body,
      'Failed to submit revision.',
    );
  }

  Future<List<String>> fetchCampuses() async {
    const fallback = [
      'Kampus Bandung',
      'Kampus Purwokerto',
      'Kampus Jakarta',
      'Kampus Surabaya',
    ];
    if (!_auth.isInitialized) return fallback;
    try {
      final response = await _auth.authorizedRequest(
        method: 'GET',
        uri: ApiConfig.restUri('/campuses', {
          'select': 'name',
          'is_active': 'eq.true',
          'order': 'created_at.asc',
        }),
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return fallback;
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! List) return fallback;
      final names = decoded
          .whereType<Map<String, dynamic>>()
          .map((e) => (e['name'] ?? '').toString().trim())
          .where((e) => e.isNotEmpty)
          .toList(growable: false);
      return names.isEmpty ? fallback : names;
    } catch (_) {
      return fallback;
    }
  }

  static CompetitionParticipation _fromRow(Map<String, dynamic> row) {
    final comp = row['competitions'] is Map<String, dynamic>
        ? row['competitions'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final statusStr = (row['status'] ?? 'planned').toString().toLowerCase();
    final status = ParticipationStatus.values.firstWhere(
      (s) => s.name == statusStr,
      orElse: () => ParticipationStatus.planned,
    );

    final formatStr = (comp['format'] ?? 'online').toString().toLowerCase();
    final mode = switch (formatStr) {
      'offline' => CompetitionMode.offline,
      'hybrid' => CompetitionMode.hybrid,
      _ => CompetitionMode.online,
    };

    final levelStr = (comp['level'] ?? 'national').toString().toLowerCase();
    final level = switch (levelStr) {
      'international' => CompetitionLevel.international,
      'university' || 'regional' => CompetitionLevel.regional,
      _ => CompetitionLevel.national,
    };

    final deadline = DateTime.tryParse(
      (comp['registration_deadline'] ?? comp['deadline'] ?? '').toString(),
    )?.toLocal();
    final compDate = DateTime.tryParse(
      (comp['competition_date'] ?? '').toString(),
    )?.toLocal();
    final compEndDate = DateTime.tryParse(
      (comp['competition_end_date'] ?? '').toString(),
    )?.toLocal();

    final prizes = comp['prizes'] is List
        ? (comp['prizes'] as List).map((e) => e.toString()).toList()
        : const <String>[];
    final requirements = comp['requirements'] is List
        ? (comp['requirements'] as List).map((e) => e.toString()).toList()
        : const <String>[];

    final timeline = <CompetitionTimelineItem>[];
    if (comp['timeline'] is List) {
      for (final item in comp['timeline'] as List) {
        if (item is Map<String, dynamic>) {
          final date = DateTime.tryParse(
            (item['date'] ?? '').toString(),
          )?.toLocal();
          final event = (item['event'] ?? item['title'] ?? '').toString();
          if (event.isNotEmpty) {
            timeline.add(
              CompetitionTimelineItem(
                title: event,
                date: date ?? deadline,
                description: item['stage']?.toString(),
              ),
            );
          }
        }
      }
    }

    final isClosed =
        (comp['status'] ?? '').toString().toLowerCase() == 'closed' ||
        (comp['status'] ?? '').toString().toLowerCase() == 'completed' ||
        (deadline != null && deadline.isBefore(DateTime.now()));

    return CompetitionParticipation(
      id: (row['id'] ?? '').toString(),
      userId: (row['user_id'] ?? '').toString(),
      competitionId: (row['competition_id'] ?? '').toString(),
      title: (comp['title'] ?? row['competition_id'] ?? '').toString(),
      status: status,
      posterUrl: comp['poster_url']?.toString() ?? '',
      startDate: compDate ?? deadline,
      endDate: compEndDate ?? compDate ?? deadline,
      mode: mode,
      category: comp['category']?.toString(),
      year: (compDate ?? deadline)?.year,
      description:
          (comp['full_description'] ?? comp['description'] ?? '').toString(),
      organizer: comp['organizer_name']?.toString() ?? 'Telkom University',
      organizerLogoUrl: comp['organizer_logo_url']?.toString(),
      teamSize: comp['max_team_members'] != null
          ? 'Max ${comp['max_team_members']} members'
          : null,
      prizePool: prizes.isNotEmpty ? prizes.first : null,
      prizeDescription: prizes.length > 1 ? prizes.join(' • ') : null,
      registrationDeadline: deadline,
      competitionDate: compDate ?? deadline,
      registrationStatus: isClosed
          ? RegistrationStatus.closed
          : RegistrationStatus.open,
      level: level,
      registrationUrl: comp['registration_url']?.toString(),
      eligibility: requirements,
      timeline: timeline,
      isBookmarked: row['is_bookmarked'] == true,
    );
  }

  static void _ensureSuccess(int statusCode, String body, String fallback) {
    if (statusCode >= 200 && statusCode < 300) return;
    throw Exception('$fallback (HTTP $statusCode)');
  }
}
