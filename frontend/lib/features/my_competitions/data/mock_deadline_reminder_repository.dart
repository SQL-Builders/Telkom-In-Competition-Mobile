/// TEMPORARY in-memory mock for the Deadline Reminder UI development.
///
/// TEMPORARY until the backend integration: this is NOT an API integration, it
/// exists only so the reminder screen can be built and demoed before the
/// endpoint contract is available. Replace it with a PostgREST/API-backed
/// implementation when the backend is ready (see
/// `deadlineReminderRepositoryProvider` in the presentation layer).
library;

import 'package:flutter/foundation.dart';

import '../domain/deadline_reminder.dart';
import 'deadline_reminder_repository.dart';

/// Temporary in-memory implementation of [DeadlineReminderRepository].
///
/// Stores at most one [DeadlineReminder] per competition id, so saving the
/// same competition again updates the existing setting instead of adding a
/// duplicate. Simulates network latency so loading states can be exercised.
class MockDeadlineReminderRepository implements DeadlineReminderRepository {
  /// Creates a mock repository.
  ///
  /// [latency] is the simulated network delay applied to fetches;
  /// [mutationLatency] is the shorter delay applied to saves so the demo feels
  /// snappy.
  MockDeadlineReminderRepository({
    this.latency = const Duration(milliseconds: 800),
    this.mutationLatency = const Duration(milliseconds: 250),
  });

  /// Simulated network latency applied to fetches.
  final Duration latency;

  /// Simulated network latency applied to saves.
  final Duration mutationLatency;

  /// Mutable in-memory store, keyed by competition id.
  final Map<String, DeadlineReminder> _store = <String, DeadlineReminder>{};

  /// Number of stored reminders; lets tests prove that saving the same
  /// competition id again never creates a duplicate entry.
  @visibleForTesting
  int get debugEntryCount => _store.length;

  @override
  Future<DeadlineReminder?> fetchReminder(String competitionId) async {
    await Future<void>.delayed(latency);
    return _store[competitionId];
  }

  @override
  Future<DeadlineReminder> saveReminder(DeadlineReminder reminder) async {
    await Future<void>.delayed(mutationLatency);
    // Upsert: replacing by key keeps exactly one setting per competition.
    _store[reminder.competitionId] = reminder;
    return reminder;
  }
}
