/// Unit tests for the Deadline Reminder storage/state layer.
///
/// The project has no mocking dependency, so the suite uses the shipped
/// [MockDeadlineReminderRepository] with zero latency and asserts the upsert
/// contract directly: one reminder per competition id, saving again replaces
/// the stored setting instead of appending. The controller group wires the
/// repository through the Riverpod providers via a [ProviderContainer]. No UI
/// is involved.
library;

import 'package:app/core/config/supabase_config.dart';
import 'package:app/features/my_competitions/data/deadline_reminder_repository.dart';
import 'package:app/features/my_competitions/data/mock_deadline_reminder_repository.dart';
import 'package:app/features/my_competitions/data/supabase_deadline_reminder_repository.dart';
import 'package:app/features/my_competitions/domain/deadline_reminder.dart';
import 'package:app/features/my_competitions/presentation/providers/deadline_reminder_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DeadlineReminder', () {
    test('offers 1, 3 and 7 days before the deadline', () {
      expect(DeadlineReminder.allowedDaysBefore, <int>[1, 3, 7]);
    });

    test('defaults to 3 days before the deadline', () {
      expect(DeadlineReminder.defaultDaysBefore, 3);
      expect(
        DeadlineReminder.allowedDaysBefore,
        contains(DeadlineReminder.defaultDaysBefore),
        reason: 'the default must be one of the offered options',
      );
    });

    test('copyWith replaces only the given fields', () {
      final base = DeadlineReminder(
        competitionId: 'competition-1',
        enabled: true,
        daysBefore: 7,
        savedAt: DateTime(2026, 10, 31, 9),
      );

      final updated = base.copyWith(enabled: false, daysBefore: 1);

      expect(updated.competitionId, 'competition-1');
      expect(updated.enabled, isFalse);
      expect(updated.daysBefore, 1);
      expect(
        updated.savedAt,
        DateTime(2026, 10, 31, 9),
        reason: 'the omitted fields are carried over',
      );
      expect(base.enabled, isTrue, reason: 'the source record is immutable');
      expect(base.daysBefore, 7);
    });

    test('fromMap, toMap, and toUpsertMap round-trip accurately', () {
      final savedAt = DateTime.utc(2026, 11, 15, 2, 30);
      final reminder = DeadlineReminder(
        competitionId: 'competition-1',
        enabled: true,
        daysBefore: 7,
        savedAt: savedAt,
      );

      final upsertMap = reminder.toUpsertMap('user-123');
      expect(upsertMap['user_id'], 'user-123');
      expect(upsertMap['competition_id'], 'competition-1');
      expect(upsertMap['enabled'], isTrue);
      expect(upsertMap['days_before'], 7);
      expect(upsertMap['saved_at'], savedAt.toIso8601String());

      final decoded = DeadlineReminder.fromMap(upsertMap);
      expect(decoded.competitionId, 'competition-1');
      expect(decoded.enabled, isTrue);
      expect(decoded.daysBefore, 7);
      expect(decoded.savedAt.toUtc(), savedAt);
      expect(decoded, equals(reminder.copyWith(savedAt: savedAt.toLocal())));
    });
  });

  group('MockDeadlineReminderRepository', () {
    test('fetchReminder returns null when nothing was saved', () async {
      final repository = _zeroLatencyRepository();

      expect(await repository.fetchReminder('competition-1'), isNull);
      expect(repository.debugEntryCount, 0);
    });

    test(
      'saveReminder persists every field and returns the saved record',
      () async {
        final repository = _zeroLatencyRepository();
        final reminder = DeadlineReminder(
          competitionId: 'competition-1',
          enabled: true,
          daysBefore: 7,
          savedAt: DateTime(2026, 10, 31, 9, 30),
        );

        final returned = await repository.saveReminder(reminder);
        final fetched = await repository.fetchReminder('competition-1');

        expect(returned.competitionId, 'competition-1');
        expect(returned.enabled, isTrue);
        expect(returned.daysBefore, 7);
        expect(returned.savedAt, DateTime(2026, 10, 31, 9, 30));
        expect(fetched?.competitionId, 'competition-1');
        expect(fetched?.enabled, isTrue);
        expect(fetched?.daysBefore, 7);
        expect(fetched?.savedAt, DateTime(2026, 10, 31, 9, 30));
        expect(repository.debugEntryCount, 1);
      },
    );

    test('saving the same competitionId again updates in place', () async {
      final repository = _zeroLatencyRepository();
      await repository.saveReminder(
        DeadlineReminder(
          competitionId: 'competition-1',
          enabled: true,
          daysBefore: 7,
          savedAt: DateTime(2026, 10, 30, 8),
        ),
      );

      final updated = await repository.saveReminder(
        DeadlineReminder(
          competitionId: 'competition-1',
          enabled: false,
          daysBefore: 1,
          savedAt: DateTime(2026, 10, 31, 9),
        ),
      );

      final fetched = await repository.fetchReminder('competition-1');

      expect(
        repository.debugEntryCount,
        1,
        reason: 'upsert must replace, never append',
      );
      expect(
        fetched?.enabled,
        isFalse,
        reason: 'the second save wins over the first',
      );
      expect(fetched?.daysBefore, 1);
      expect(fetched?.savedAt, DateTime(2026, 10, 31, 9));
      expect(updated.enabled, isFalse);
      expect(updated.daysBefore, 1);
    });

    test('saving different competitionIds yields separate entries', () async {
      final repository = _zeroLatencyRepository();

      await repository.saveReminder(
        DeadlineReminder(
          competitionId: 'competition-1',
          enabled: true,
          daysBefore: 3,
          savedAt: DateTime(2026, 10, 31, 9),
        ),
      );
      await repository.saveReminder(
        DeadlineReminder(
          competitionId: 'competition-2',
          enabled: false,
          daysBefore: 1,
          savedAt: DateTime(2026, 10, 31, 10),
        ),
      );

      expect(repository.debugEntryCount, 2);
      final first = await repository.fetchReminder('competition-1');
      final second = await repository.fetchReminder('competition-2');
      expect(first?.enabled, isTrue);
      expect(first?.daysBefore, 3);
      expect(second?.enabled, isFalse);
      expect(second?.daysBefore, 1);
    });

    test('fetchReminder of an unknown id stays null', () async {
      final repository = _zeroLatencyRepository();
      await repository.saveReminder(
        DeadlineReminder(
          competitionId: 'competition-1',
          enabled: true,
          daysBefore: 3,
          savedAt: DateTime(2026, 10, 31, 9),
        ),
      );

      expect(await repository.fetchReminder('competition-999'), isNull);
      expect(repository.debugEntryCount, 1);
    });
  });

  group('DeadlineReminderController', () {
    test('build loads null when nothing was saved yet', () async {
      final repository = _zeroLatencyRepository();
      final container = _createContainer(repository);

      final initial = await container.read(
        deadlineReminderControllerProvider('competition-1').future,
      );

      expect(initial, isNull);
      expect(
        container.read(deadlineReminderControllerProvider('competition-1')),
        isA<AsyncData<DeadlineReminder?>>(),
      );
    });

    test(
      'save persists through the repository and publishes the saved record',
      () async {
        final repository = _zeroLatencyRepository();
        final container = _createContainer(repository);
        final provider = deadlineReminderControllerProvider('competition-1');
        await container.read(provider.future);
        final beforeSave = DateTime.now();

        final saved = await container
            .read(provider.notifier)
            .save(enabled: true, daysBefore: 7);

        expect(saved.competitionId, 'competition-1');
        expect(saved.enabled, isTrue);
        expect(saved.daysBefore, 7);
        expect(
          saved.savedAt.isBefore(beforeSave),
          isFalse,
          reason: 'save stamps the record with the current time',
        );

        final state = container.read(provider);
        expect(state, isA<AsyncData<DeadlineReminder?>>());
        expect(state.requireValue?.enabled, isTrue);
        expect(state.requireValue?.daysBefore, 7);

        final persisted = await repository.fetchReminder('competition-1');
        expect(persisted?.daysBefore, 7);
        expect(repository.debugEntryCount, 1);
      },
    );

    test(
      'saving the same id twice updates state and keeps one entry',
      () async {
        final repository = _zeroLatencyRepository();
        final container = _createContainer(repository);
        final provider = deadlineReminderControllerProvider('competition-1');
        await container.read(provider.future);
        final notifier = container.read(provider.notifier);

        await notifier.save(enabled: true, daysBefore: 7);
        final second = await notifier.save(enabled: false, daysBefore: 1);

        expect(second.enabled, isFalse);
        expect(second.daysBefore, 1);
        final state = container.read(provider);
        expect(state.requireValue?.enabled, isFalse);
        expect(state.requireValue?.daysBefore, 1);
        expect(
          repository.debugEntryCount,
          1,
          reason:
              'saving the same competitionId is an upsert, never a duplicate',
        );
      },
    );

    test('family keys isolate different competitions', () async {
      final repository = _zeroLatencyRepository();
      final container = _createContainer(repository);
      final first = deadlineReminderControllerProvider('competition-1');
      final second = deadlineReminderControllerProvider('competition-2');
      await container.read(first.future);
      await container.read(second.future);

      await container.read(first.notifier).save(enabled: true, daysBefore: 3);

      expect(container.read(first).requireValue?.daysBefore, 3);
      expect(
        container.read(second).requireValue,
        isNull,
        reason: 'the other family key keeps its own state',
      );
      expect(repository.debugEntryCount, 1);
    });

    test('save rejects daysBefore outside 1, 3, 7', () async {
      final repository = _zeroLatencyRepository();
      final container = _createContainer(repository);
      final provider = deadlineReminderControllerProvider('competition-1');
      await container.read(provider.future);

      await expectLater(
        container.read(provider.notifier).save(enabled: true, daysBefore: 2),
        throwsArgumentError,
      );

      expect(
        await repository.fetchReminder('competition-1'),
        isNull,
        reason: 'an invalid daysBefore must not be persisted',
      );
      expect(repository.debugEntryCount, 0);
      expect(container.read(provider).requireValue, isNull);
    });

    test('re-fetches reminder when auth state changes', () async {
      final repository = _CountingDeadlineReminderRepository();
      final container = _createContainer(repository);
      final provider = deadlineReminderControllerProvider('competition-1');

      await container.read(provider.future);
      expect(repository.fetchCount, 1);

      SupabaseConfig.authStateListenable.value++;
      await container.read(provider.future);
      expect(repository.fetchCount, 2);
    });
  });

  group('SupabaseDeadlineReminderRepository', () {
    test('provider defaults to SupabaseDeadlineReminderRepository', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(
        container.read(deadlineReminderRepositoryProvider),
        isA<SupabaseDeadlineReminderRepository>(),
      );
    });

    test(
      'returns null/empty when Supabase is not initialized and requires sign-in on save',
      () async {
        final repository = SupabaseDeadlineReminderRepository(
          localStore: _InMemoryLocalStore(),
        );

        expect(await repository.fetchReminder('competition-1'), isNull);
        expect(await repository.fetchAllReminders(), isEmpty);

        await expectLater(
          repository.saveReminder(
            DeadlineReminder(
              competitionId: 'competition-1',
              enabled: true,
              daysBefore: 3,
              savedAt: DateTime(2026, 11, 15, 9),
            ),
          ),
          throwsStateError,
        );
      },
    );

    test('rejects invalid daysBefore before touching backend', () async {
      final repository = SupabaseDeadlineReminderRepository(
        localStore: _InMemoryLocalStore(),
      );

      await expectLater(
        repository.saveReminder(
          DeadlineReminder(
            competitionId: 'competition-1',
            enabled: true,
            daysBefore: 5,
            savedAt: DateTime(2026, 11, 15, 9),
          ),
        ),
        throwsArgumentError,
      );
    });
  });
}

class _CountingDeadlineReminderRepository implements DeadlineReminderRepository {
  int fetchCount = 0;

  @override
  Future<DeadlineReminder?> fetchReminder(String competitionId) async {
    fetchCount++;
    return null;
  }

  @override
  Future<DeadlineReminder> saveReminder(DeadlineReminder reminder) async {
    return reminder;
  }
}

class _InMemoryLocalStore implements DeadlineReminderLocalStore {
  final Map<String, DeadlineReminder> _store = <String, DeadlineReminder>{};

  String _key(String userId, String competitionId) => '$userId::$competitionId';

  @override
  Future<void> delete(String userId, String competitionId) async {
    _store.remove(_key(userId, competitionId));
  }

  @override
  Future<DeadlineReminder?> read(String userId, String competitionId) async {
    return _store[_key(userId, competitionId)];
  }

  @override
  Future<void> write(String userId, DeadlineReminder reminder) async {
    _store[_key(userId, reminder.competitionId)] = reminder;
  }
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/// Creates a zero-latency [MockDeadlineReminderRepository] so tests do not pay
/// the simulated network delay.
MockDeadlineReminderRepository _zeroLatencyRepository() =>
    MockDeadlineReminderRepository(
      latency: Duration.zero,
      mutationLatency: Duration.zero,
    );

/// Creates a [ProviderContainer] wired to [repository] and disposes it on
/// teardown.
ProviderContainer _createContainer(DeadlineReminderRepository repository) {
  final container = ProviderContainer(
    overrides: <Override>[
      deadlineReminderRepositoryProvider.overrideWithValue(repository),
    ],
  );
  addTearDown(container.dispose);
  return container;
}
