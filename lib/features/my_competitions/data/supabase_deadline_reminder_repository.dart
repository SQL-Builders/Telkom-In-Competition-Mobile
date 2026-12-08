import 'dart:convert';

import 'package:app/core/config/supabase_config.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/deadline_reminder.dart';
import 'deadline_reminder_repository.dart';

/// Persistent local cache contract for [SupabaseDeadlineReminderRepository].
///
/// Stores one [DeadlineReminder] per `(userId, competitionId)` pair so reminder
/// preferences survive app restarts even while offline or before the Supabase
/// `deadline_reminders` table migration has been applied.
abstract class DeadlineReminderLocalStore {
  Future<DeadlineReminder?> read(String userId, String competitionId);

  Future<void> write(String userId, DeadlineReminder reminder);

  Future<void> delete(String userId, String competitionId);
}

/// [DeadlineReminderLocalStore] backed by [FlutterSecureStorage].
class SecureDeadlineReminderLocalStore implements DeadlineReminderLocalStore {
  SecureDeadlineReminderLocalStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(),
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );

  final FlutterSecureStorage _storage;

  static String _key(String userId, String competitionId) =>
      'deadline_reminder_${userId}_$competitionId';

  @override
  Future<DeadlineReminder?> read(String userId, String competitionId) async {
    final raw = await _storage.read(key: _key(userId, competitionId));
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      return DeadlineReminder.fromMap(decoded);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String userId, DeadlineReminder reminder) async {
    await _storage.write(
      key: _key(userId, reminder.competitionId),
      value: jsonEncode(reminder.toMap()),
    );
  }

  @override
  Future<void> delete(String userId, String competitionId) async {
    await _storage.delete(key: _key(userId, competitionId));
  }
}

/// Supabase-backed [DeadlineReminderRepository] for `public.deadline_reminders`.
///
/// Mirrors the pattern of `NotificationRepository`:
/// - Reads and upserts per `(user_id, competition_id)` in Supabase.
/// - Mirrors saved records to a persistent local store so reminder settings
///   survive app restarts when offline or before the SQL migration is applied.
class SupabaseDeadlineReminderRepository implements DeadlineReminderRepository {
  SupabaseDeadlineReminderRepository({
    SupabaseClient? client,
    DeadlineReminderLocalStore? localStore,
  }) : _clientOverride = client,
       _localStore = localStore ?? SecureDeadlineReminderLocalStore();

  static const String tableName = 'deadline_reminders';

  final SupabaseClient? _clientOverride;
  final DeadlineReminderLocalStore _localStore;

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
      throw StateError(
        'User must be signed in to manage deadline reminders.',
      );
    }
    return userId;
  }

  static bool _isMissingTableError(Object error) {
    if (error is! PostgrestException) {
      return false;
    }
    return error.code == 'PGRST205' || error.code == '42P01';
  }

  Future<DeadlineReminder?> _safeLocalRead(
    String userId,
    String competitionId,
  ) async {
    try {
      return await _localStore.read(userId, competitionId);
    } catch (_) {
      return null;
    }
  }

  Future<void> _safeLocalWrite(
    String userId,
    DeadlineReminder reminder,
  ) async {
    try {
      await _localStore.write(userId, reminder);
    } catch (_) {
      // Best-effort cache write; Supabase remains the primary store.
    }
  }

  Future<void> _safeLocalDelete(String userId, String competitionId) async {
    try {
      await _localStore.delete(userId, competitionId);
    } catch (_) {
      // Best-effort cache cleanup.
    }
  }

  @override
  Future<DeadlineReminder?> fetchReminder(String competitionId) async {
    final userId = _currentUserId;
    if (userId == null) {
      return null;
    }

    try {
      final row = await _client
          .from(tableName)
          .select()
          .eq('user_id', userId)
          .eq('competition_id', competitionId)
          .maybeSingle();

      if (row == null) {
        await _safeLocalDelete(userId, competitionId);
        return null;
      }

      final reminder = DeadlineReminder.fromMap(row);
      await _safeLocalWrite(userId, reminder);
      return reminder;
    } catch (error) {
      final cached = await _safeLocalRead(userId, competitionId);
      if (cached != null) {
        return cached;
      }
      if (_isMissingTableError(error)) {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<DeadlineReminder> saveReminder(DeadlineReminder reminder) async {
    if (!DeadlineReminder.allowedDaysBefore.contains(reminder.daysBefore)) {
      throw ArgumentError.value(
        reminder.daysBefore,
        'daysBefore',
        'Must be one of ${DeadlineReminder.allowedDaysBefore}',
      );
    }

    final userId = _requireUserId();

    try {
      final row = await _client
          .from(tableName)
          .upsert(
            reminder.toUpsertMap(userId),
            onConflict: 'user_id,competition_id',
          )
          .select()
          .single();

      final saved = DeadlineReminder.fromMap(row);
      await _safeLocalWrite(userId, saved);
      return saved;
    } catch (error) {
      if (_isMissingTableError(error)) {
        await _localStore.write(userId, reminder);
        return reminder;
      }
      rethrow;
    }
  }

  /// Fetches all saved deadline reminders for the signed-in user.
  Future<List<DeadlineReminder>> fetchAllReminders() async {
    final userId = _currentUserId;
    if (userId == null) {
      return const [];
    }

    try {
      final rows = await _client
          .from(tableName)
          .select()
          .eq('user_id', userId)
          .order('saved_at', ascending: false);

      final reminders = rows
          .map(DeadlineReminder.fromMap)
          .toList(growable: false);
      for (final reminder in reminders) {
        await _safeLocalWrite(userId, reminder);
      }
      return reminders;
    } catch (error) {
      if (_isMissingTableError(error)) {
        return const [];
      }
      rethrow;
    }
  }
}
