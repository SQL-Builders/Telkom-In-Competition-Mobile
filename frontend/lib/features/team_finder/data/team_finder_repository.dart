import 'dart:convert';

import 'package:app/core/config/api_config.dart';
import 'package:app/core/services/auth_session_service.dart';

import '../domain/team_post.dart';

class TeamFinderRepository {
  TeamFinderRepository({AuthSessionService? authService})
    : _authOverride = authService;

  final AuthSessionService? _authOverride;

  AuthSessionService get _auth => _authOverride ?? AuthSessionService.instance;

  Future<List<TeamPost>> fetchTeams() async {
    if (!_auth.hasActiveSession) return const [];

    final response = await _auth.authorizedRequest(
      method: 'GET',
      uri: ApiConfig.restUri('/team_posts', {
        'select': '*',
        'order': 'created_at.desc',
      }),
    );
    _ensureSuccess(response.statusCode, response.body, 'Failed to load teams.');

    final decoded = jsonDecode(response.body);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(TeamPost.fromMap)
        .toList(growable: false);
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
    required String teamName,
    required String competitionTitle,
    required String category,
    required String description,
    required List<String> neededRoles,
    required int maxMembers,
  }) async {
    final response = await _auth.authorizedRequest(
      method: 'POST',
      uri: ApiConfig.restUri('/team_posts'),
      headers: const {'Prefer': 'return=representation'},
      body: {
        'team_name': teamName.trim(),
        'competition_title': competitionTitle.trim(),
        'category': category,
        'description': description.trim(),
        'needed_roles': neededRoles,
        'max_members': maxMembers,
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

  Future<TeamJoinRequest> submitJoinRequest({
    required String teamId,
    required String appliedRole,
    required String message,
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
