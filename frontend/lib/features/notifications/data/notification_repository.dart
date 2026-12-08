import 'dart:convert';

import 'package:app/core/config/api_config.dart';
import 'package:app/core/services/auth_session_service.dart';

import '../domain/app_notification.dart';
import '../domain/notification_preferences.dart';

/// PostgREST-backed repository for in-app notifications and user preferences.
class NotificationRepository {
  NotificationRepository({AuthSessionService? authService})
    : _authOverride = authService;

  final AuthSessionService? _authOverride;

  AuthSessionService get _auth => _authOverride ?? AuthSessionService.instance;

  String? get _currentUserId {
    if (!_auth.isInitialized) return null;
    return _auth.currentUserId;
  }

  String _requireUserId() {
    final userId = _currentUserId;
    if (userId == null) {
      throw StateError('User must be signed in to manage notifications.');
    }
    return userId;
  }

  Future<List<AppNotification>> fetchNotifications() async {
    final userId = _currentUserId;
    if (userId == null) return const [];

    final response = await _auth.authorizedRequest(
      method: 'GET',
      uri: ApiConfig.restUri('/notifications', {
        'select': '*',
        'order': 'created_at.desc',
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Failed to load notifications.',
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(AppNotification.fromMap)
        .toList(growable: false);
  }

  /// PostgREST does not provide WebSocket streams; notifications refresh on
  /// screen load and pull-to-refresh.
  Stream<List<AppNotification>> watchNotifications() => const Stream.empty();

  Future<void> markAsRead(String notificationId) async {
    _requireUserId();
    final response = await _auth.authorizedRequest(
      method: 'PATCH',
      uri: ApiConfig.restUri('/notifications', {'id': 'eq.$notificationId'}),
      body: const {'is_read': true},
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Failed to update notification.',
        statusCode: response.statusCode,
      );
    }
  }

  Future<void> markAllAsRead() async {
    _requireUserId();
    final response = await _auth.authorizedRequest(
      method: 'PATCH',
      uri: ApiConfig.restUri('/notifications', {'is_read': 'eq.false'}),
      body: const {'is_read': true},
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Failed to mark notifications as read.',
        statusCode: response.statusCode,
      );
    }
  }

  Future<NotificationPreferences> fetchPreferences() async {
    final userId = _currentUserId;
    if (userId == null) return NotificationPreferences.defaults;

    final response = await _auth.authorizedRequest(
      method: 'GET',
      uri: ApiConfig.restUri('/notification_preferences', {
        'select': '*',
        'limit': '1',
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Failed to load notification preferences.',
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List || decoded.isEmpty) {
      return NotificationPreferences.defaults;
    }
    final first = decoded.first;
    if (first is! Map<String, dynamic>) {
      return NotificationPreferences.defaults;
    }
    return NotificationPreferences.fromMap(first);
  }

  Future<NotificationPreferences> savePreferences(
    NotificationPreferences preferences,
  ) async {
    final userId = _requireUserId();
    final response = await _auth.authorizedRequest(
      method: 'POST',
      uri: ApiConfig.restUri('/notification_preferences', {
        'on_conflict': 'user_id',
      }),
      headers: const {'Prefer': 'resolution=merge-duplicates,return=representation'},
      body: {
        'user_id': userId,
        'deadline_reminders': preferences.deadlineReminders,
        'relevant_competitions': preferences.relevantCompetitions,
        'competition_updates': preferences.competitionUpdates,
      },
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Failed to save notification preferences.',
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is List &&
        decoded.isNotEmpty &&
        decoded.first is Map<String, dynamic>) {
      return NotificationPreferences.fromMap(
        decoded.first as Map<String, dynamic>,
      );
    }
    return preferences;
  }
}
