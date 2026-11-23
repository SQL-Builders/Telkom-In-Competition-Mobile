import 'package:app/core/config/supabase_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/app_notification.dart';
import '../domain/notification_preferences.dart';

/// Supabase-backed repository for in-app notifications and user preferences.
class NotificationRepository {
  NotificationRepository({SupabaseClient? client}) : _clientOverride = client;

  final SupabaseClient? _clientOverride;

  SupabaseClient get _client => _clientOverride ?? SupabaseConfig.client;

  String? get _currentUserId {
    if (_clientOverride == null && !SupabaseConfig.isInitialized) {
      return null;
    }
    return _client.auth.currentUser?.id;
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

    final rows = await _client
        .from('notifications')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    return rows.map(AppNotification.fromMap).toList(growable: false);
  }

  Stream<List<AppNotification>> watchNotifications() {
    final userId = _currentUserId;
    if (userId == null) {
      return Stream.value(const []);
    }

    return _client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .map((rows) => rows.map(AppNotification.fromMap).toList(growable: false));
  }

  Future<void> markAsRead(String notificationId) async {
    final userId = _requireUserId();
    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('id', notificationId)
        .eq('user_id', userId);
  }

  Future<void> markAllAsRead() async {
    final userId = _requireUserId();
    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', userId)
        .eq('is_read', false);
  }

  Future<NotificationPreferences> fetchPreferences() async {
    final userId = _currentUserId;
    if (userId == null) return NotificationPreferences.defaults;

    final row = await _client
        .from('notification_preferences')
        .select()
        .eq('user_id', userId)
        .maybeSingle();

    if (row == null) return NotificationPreferences.defaults;
    return NotificationPreferences.fromMap(row);
  }

  Future<NotificationPreferences> savePreferences(
    NotificationPreferences preferences,
  ) async {
    final userId = _requireUserId();
    final row = await _client
        .from('notification_preferences')
        .upsert(preferences.toUpsertMap(userId), onConflict: 'user_id')
        .select()
        .single();

    return NotificationPreferences.fromMap(row);
  }
}
