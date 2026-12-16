import 'dart:convert';

import 'package:app/core/config/api_config.dart';
import 'package:app/core/services/auth_session_service.dart';

import '../domain/team_post.dart';

class TeamFinderRepository {
  TeamFinderRepository({AuthSessionService? authService})
    : _authOverride = authService;

  final AuthSessionService? _authOverride;

  AuthSessionService get _auth => _authOverride ?? AuthSessionService.instance;

  static const _teamSelectColumns =
      'id,leader_id,leader_name,team_name,competition_id,competition_title,'
      'category,description,needed_roles,max_members,current_members,'
      'status,is_recruiting,created_at,team_members(*)';

  Future<List<TeamPost>> fetchTeams() async {
    if (!_auth.hasActiveSession) return const [];

    final response = await _auth.authorizedRequest(
      method: 'GET',
      uri: ApiConfig.restUri('/team_posts', {
        'select': _teamSelectColumns,
        'order': 'created_at.desc',
      }),
    );
    _ensureSuccess(response.statusCode, response.body, 'Failed to load teams.');

    final decoded = jsonDecode(response.body);
    if (decoded is! List) return const [];
    final rawList = decoded
        .whereType<Map<String, dynamic>>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList(growable: false);
    final uid = _auth.currentUserId;
    if (uid != null) {
      await Future.wait(
        rawList.map((row) async {
          final teamId = row['id']?.toString() ?? '';
          final isLeader = row['leader_id']?.toString() == uid;
          final members = row['team_members'];
          final isMember = members is List &&
              members.any((m) => m is Map && m['user_id']?.toString() == uid);
          if (teamId.isNotEmpty && (isLeader || isMember)) {
            final code = await fetchInviteCode(teamId);
            if (code != null && code.isNotEmpty) {
              row['invite_code'] = code;
            }
          }
        }),
      );
    }
    return rawList.map(TeamPost.fromMap).toList(growable: false);
  }

  Future<String?> fetchInviteCode(String teamId) async {
    try {
      final res = await _auth.authorizedRequest(
        method: 'POST',
        uri: ApiConfig.restUri('/rpc/get_my_team_invite_code'),
        body: {'p_team_id': teamId},
      );
      if (res.statusCode < 200 || res.statusCode >= 300) return null;
      final decoded = jsonDecode(res.body);
      return decoded is String ? decoded : decoded?.toString();
    } catch (_) {
      return null;
    }
  }

  Future<List<TeamJoinRequest>> fetchJoinRequests() async {
    if (!_auth.hasActiveSession) return const [];

    final response = await _auth.authorizedRequest(
      method: 'GET',
      uri: ApiConfig.restUri('/team_join_requests', {
        'select': '*',
        'order': 'created_at.desc',
      }),
    );
    _ensureSuccess(
      response.statusCode,
      response.body,
      'Failed to load join requests.',
    );

    final decoded = jsonDecode(response.body);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(TeamJoinRequest.fromMap)
        .toList(growable: false);
  }

  Future<TeamPost> createTeam({
    String? competitionId,
    required String teamName,
    required String competitionTitle,
    required String category,
    required String description,
    required List<String> neededRoles,
    required int maxMembers,
    bool isRecruiting = true,
  }) async {
    final response = await _auth.authorizedRequest(
      method: 'POST',
      uri: ApiConfig.restUri('/team_posts', {'select': _teamSelectColumns}),
      headers: const {'Prefer': 'return=representation'},
      body: {
        if (competitionId != null && competitionId.isNotEmpty)
          'competition_id': competitionId,
        'team_name': teamName.trim(),
        'competition_title': competitionTitle.trim(),
        'category': category,
        'description': description.trim(),
        'needed_roles': neededRoles,
        'max_members': maxMembers,
        'is_recruiting': isRecruiting,
      },
    );
    _ensureSuccess(
      response.statusCode,
      response.body,
      'Failed to publish team post.',
    );

    final decoded = jsonDecode(response.body);
    if (decoded is List &&
        decoded.isNotEmpty &&
        decoded.first is Map<String, dynamic>) {
      return TeamPost.fromMap(decoded.first as Map<String, dynamic>);
    }
    throw const ApiException('Unexpected server response.');
  }

  Future<void> publishRecruitment({
    required String teamId,
    required String description,
    required List<String> neededRoles,
  }) async {
    final response = await _auth.authorizedRequest(
      method: 'PATCH',
      uri: ApiConfig.restUri('/team_posts', {'id': 'eq.$teamId'}),
      body: {
        'description': description.trim(),
        'needed_roles': neededRoles,
        'is_recruiting': true,
        'status': 'open',
      },
    );
    _ensureSuccess(
      response.statusCode,
      response.body,
      'Failed to publish team recruitment.',
    );
  }

  Future<Map<String, dynamic>> joinTeamByCode(String inviteCode) async {
    final response = await _auth.authorizedRequest(
      method: 'POST',
      uri: ApiConfig.restUri('/rpc/join_team_by_code'),
      body: {'p_invite_code': inviteCode.trim().toUpperCase()},
    );
    _ensureSuccess(
      response.statusCode,
      response.body,
      'Failed to join team with invite code.',
    );
    final decoded = jsonDecode(response.body);
    return decoded is Map<String, dynamic> ? decoded : const {};
  }

  Future<TeamJoinRequest> submitJoinRequest({
    required String teamId,
    required String appliedRole,
    required String message,
    String whatsappNumber = '',
    required List<String> portfolioLinks,
  }) async {
    final response = await _auth.authorizedRequest(
      method: 'POST',
      uri: ApiConfig.restUri('/team_join_requests'),
      headers: const {'Prefer': 'return=representation'},
      body: {
        'team_id': teamId,
        'applied_role': appliedRole.trim(),
        'message': message.trim(),
        'whatsapp_number': whatsappNumber.trim(),
        'portfolio_links': portfolioLinks,
      },
    );
    _ensureSuccess(
      response.statusCode,
      response.body,
      'Failed to submit join request.',
    );

    final decoded = jsonDecode(response.body);
    if (decoded is List &&
        decoded.isNotEmpty &&
        decoded.first is Map<String, dynamic>) {
      return TeamJoinRequest.fromMap(decoded.first as Map<String, dynamic>);
    }
    throw const ApiException('Unexpected server response.');
  }

  Future<void> cancelJoinRequest(String requestId) async {
    final response = await _auth.authorizedRequest(
      method: 'PATCH',
      uri: ApiConfig.restUri('/team_join_requests', {'id': 'eq.$requestId'}),
      body: const {'status': 'cancelled'},
    );
    _ensureSuccess(
      response.statusCode,
      response.body,
      'Failed to cancel request.',
    );
  }

  Future<void> reviewJoinRequest({
    required String requestId,
    required bool accept,
    String note = '',
  }) async {
    final response = await _auth.authorizedRequest(
      method: 'POST',
      uri: ApiConfig.restUri('/rpc/review_team_join_request'),
      body: {
        'p_request_id': requestId,
        'p_decision': accept ? 'accepted' : 'rejected',
        'p_note': note.trim(),
      },
    );
    _ensureSuccess(
      response.statusCode,
      response.body,
      'Failed to process join request.',
    );
  }

  void _ensureSuccess(int statusCode, String body, String fallback) {
    if (statusCode >= 200 && statusCode < 300) return;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final msg = decoded['message'] as String?;
        if (msg != null && msg.trim().isNotEmpty) {
          throw ApiException(msg.trim(), statusCode: statusCode);
        }
      }
    } on ApiException {
      rethrow;
    } catch (_) {}
    throw ApiException(fallback, statusCode: statusCode);
  }
}
