/// Unit tests for the My Competitions data source and Riverpod providers.
///
/// The project has no mocking dependency (`mocktail`/`test` are unavailable),
/// so the tests hand-roll [_FakeMyCompetitionsRepository]: it records every
/// call, mirrors the shipped mock's seed data, runs with zero latency and can
/// be configured to fail on demand (including "fail the next fetch once").
library;

import 'dart:async';

import 'package:app/features/my_competitions/data/mock_my_competitions_repository.dart';
import 'package:app/features/my_competitions/data/my_competitions_repository.dart';
import 'package:app/features/my_competitions/domain/competition_participation.dart';
import 'package:app/features/my_competitions/presentation/providers/my_competitions_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MockMyCompetitionsRepository', () {
    test('returns four seeds, exactly one per status', () async {
      final repository = MockMyCompetitionsRepository(
        latency: Duration.zero,
        mutationLatency: Duration.zero,
      );

      final participations = await repository.fetchParticipations();

      expect(participations, hasLength(4));
      expect(participations.map((p) => p.id).toList(), <String>[
        'participation-1',
        'participation-2',
        'participation-3',
        'participation-4',
      ]);
      for (final status in ParticipationStatus.values) {
        expect(
          participations.where((p) => p.status == status),
          hasLength(1),
          reason: 'expected exactly one seed with status ${status.name}',
        );
      }
      expect(participations.map((p) => p.competitionId).toList(), <String>[
        'competition-1',
        'competition-2',
        'competition-3',
        'competition-4',
      ]);
      expect(participations.every((p) => p.posterUrl == null), isTrue);
      expect(
        participations.where((p) => p.isBookmarked),
        hasLength(1),
        reason: 'only participation-1 is bookmarked in the seed data',
      );
      expect(participations.first.isBookmarked, isTrue);
    });

    test('exactly three of the four seeds count as active', () async {
      final participations = await MockMyCompetitionsRepository(
        latency: Duration.zero,
        mutationLatency: Duration.zero,
      ).fetchParticipations();

      final active = participations.where(
        (p) => activeParticipationStatuses.contains(p.status),
      );

      expect(active, hasLength(3));
      expect(active.map((p) => p.status).toSet(), activeParticipationStatuses);
    });

    test('returns an unmodifiable list', () async {
      final repository = MockMyCompetitionsRepository(
        latency: Duration.zero,
        mutationLatency: Duration.zero,
      );
      final participations = await repository.fetchParticipations();

      expect(
        () => participations.add(participations.first),
        throwsUnsupportedError,
      );
      expect(participations.clear, throwsUnsupportedError);
    });

    test('updateStatus persists the new status of a known id', () async {
      final repository = MockMyCompetitionsRepository(
        latency: Duration.zero,
        mutationLatency: Duration.zero,
      );

      await repository.updateStatus(
        'participation-1',
        ParticipationStatus.completed,
      );
      final participations = await repository.fetchParticipations();
      final updated = participations.firstWhere(
        (p) => p.id == 'participation-1',
      );

      expect(updated.status, ParticipationStatus.completed);
      // Untouched fields survive the mutation.
      expect(updated.competitionName, 'GEMASTIK XIX 2026');
      expect(updated.isBookmarked, isTrue);
      expect(updated.mode, CompetitionMode.online);
      expect(
        participations.where((p) => p.status == ParticipationStatus.completed),
        hasLength(2),
      );
    });

    test('setBookmark persists the flag of a known id', () async {
      final repository = MockMyCompetitionsRepository(
        latency: Duration.zero,
        mutationLatency: Duration.zero,
      );

      await repository.setBookmark('participation-2', true);
      final participations = await repository.fetchParticipations();

      expect(
        participations
            .firstWhere((p) => p.id == 'participation-2')
            .isBookmarked,
        isTrue,
      );
      // The status is untouched by a bookmark change.
      expect(
        participations.firstWhere((p) => p.id == 'participation-2').status,
        ParticipationStatus.preparing,
      );
      expect(participations.where((p) => p.isBookmarked), hasLength(2));
    });

    test('updateStatus and setBookmark silently ignore unknown ids', () async {
      final repository = MockMyCompetitionsRepository(
        latency: Duration.zero,
        mutationLatency: Duration.zero,
      );

      await expectLater(
        repository.updateStatus('unknown-id', ParticipationStatus.completed),
        completes,
      );
      await expectLater(repository.setBookmark('unknown-id', true), completes);

      final participations = await repository.fetchParticipations();
      expect(participations, hasLength(4));
      expect(
        participations.map((p) => p.status).toList(),
        <ParticipationStatus>[
          ParticipationStatus.planned,
          ParticipationStatus.preparing,
          ParticipationStatus.registered,
          ParticipationStatus.completed,
        ],
      );
      expect(participations.where((p) => p.isBookmarked), hasLength(1));
    });

    test('fetchParticipations throws when throwOnFetch is true', () async {
      final repository = MockMyCompetitionsRepository(
        latency: Duration.zero,
        mutationLatency: Duration.zero,
        throwOnFetch: true,
      );

      await expectLater(
        repository.fetchParticipations(),
        throwsA(isA<Exception>()),
      );
    });
  });

  group('MyCompetitionsController initial load', () {
    test(
      'loads the four participations and exposes the derived counts',
      () async {
        final fake = _FakeMyCompetitionsRepository();
        final container = _createContainer(fake);

        final participations = await container.read(
          myCompetitionsControllerProvider.future,
        );

        expect(participations, hasLength(4));
        expect(fake.fetchCount, 1);
        expect(
          container.read(myCompetitionsControllerProvider).requireValue,
          hasLength(4),
        );
        expect(
          container.read(
            participationCountByStatusProvider(ParticipationStatus.planned),
          ),
          1,
        );
        expect(
          container.read(
            participationCountByStatusProvider(ParticipationStatus.preparing),
          ),
          1,
        );
        expect(
          container.read(
            participationCountByStatusProvider(ParticipationStatus.registered),
          ),
          1,
        );
        expect(
          container.read(
            participationCountByStatusProvider(ParticipationStatus.completed),
          ),
          1,
        );
        expect(container.read(activeParticipationCountProvider), 3);
      },
    );

    test('defaults the selected status tab to planned', () {
      final container = _createContainer(_FakeMyCompetitionsRepository());

      expect(
        container.read(selectedStatusTabProvider),
        ParticipationStatus.planned,
      );
    });
  });

  group('MyCompetitionsController.updateStatus', () {
    test(
      'moves one participation between statuses and refreshes the counts',
      () async {
        final fake = _FakeMyCompetitionsRepository();
        final container = _createContainer(fake);
        final before = await container.read(
          myCompetitionsControllerProvider.future,
        );

        await container
            .read(myCompetitionsControllerProvider.notifier)
            .updateStatus('participation-1', ParticipationStatus.completed);

        final after = container
            .read(myCompetitionsControllerProvider)
            .requireValue;
        expect(
          identical(after, before),
          isFalse,
          reason: 'updateStatus must publish a brand new list instance',
        );
        expect(after, hasLength(4));

        final updated = after.firstWhere((p) => p.id == 'participation-1');
        expect(updated.status, ParticipationStatus.completed);
        expect(updated.competitionName, 'GEMASTIK XIX 2026');
        expect(updated.isBookmarked, isTrue);
        expect(
          after
              .where((p) => p.id != 'participation-1')
              .map((p) => p.status)
              .toList(),
          <ParticipationStatus>[
            ParticipationStatus.preparing,
            ParticipationStatus.registered,
            ParticipationStatus.completed,
          ],
        );

        expect(
          container.read(
            participationCountByStatusProvider(ParticipationStatus.planned),
          ),
          0,
        );
        expect(
          container.read(
            participationCountByStatusProvider(ParticipationStatus.completed),
          ),
          2,
        );
        expect(container.read(activeParticipationCountProvider), 2);

        expect(fake.updateStatusCalls, hasLength(1));
        expect(fake.updateStatusCalls.single.$1, 'participation-1');
        expect(fake.updateStatusCalls.single.$2, ParticipationStatus.completed);
        expect(fake.calls, <String>[
          'fetchParticipations',
          'updateStatus(participation-1, completed)',
        ]);
      },
    );

    test(
      'forwards unknown ids to the repository but leaves the list unchanged',
      () async {
        final fake = _FakeMyCompetitionsRepository();
        final container = _createContainer(fake);
        final before = await container.read(
          myCompetitionsControllerProvider.future,
        );

        await container
            .read(myCompetitionsControllerProvider.notifier)
            .updateStatus('participation-999', ParticipationStatus.completed);

        final after = container
            .read(myCompetitionsControllerProvider)
            .requireValue;
        expect(
          after.map((p) => p.id).toList(),
          before.map((p) => p.id).toList(),
        );
        expect(
          after.map((p) => p.status).toList(),
          before.map((p) => p.status).toList(),
        );
        expect(container.read(activeParticipationCountProvider), 3);
        expect(fake.updateStatusCalls.single.$1, 'participation-999');
      },
    );

    test(
      'propagates a repository failure and keeps the previous data',
      () async {
        final fake = _FakeMyCompetitionsRepository(throwOnUpdateStatus: true);
        final container = _createContainer(fake);
        await container.read(myCompetitionsControllerProvider.future);

        await expectLater(
          container
              .read(myCompetitionsControllerProvider.notifier)
              .updateStatus('participation-1', ParticipationStatus.completed),
          throwsA(isA<_FakeRepositoryException>()),
        );

        final state = container.read(myCompetitionsControllerProvider);
        expect(state.hasError, isFalse);
        expect(
          state.requireValue
              .firstWhere((p) => p.id == 'participation-1')
              .status,
          ParticipationStatus.planned,
        );
        expect(container.read(activeParticipationCountProvider), 3);
      },
    );
  });

  group('MyCompetitionsController.toggleBookmark', () {
    test(
      'flips the flag, publishes new state and calls the repository twice',
      () async {
        final fake = _FakeMyCompetitionsRepository();
        final container = _createContainer(fake);
        final before = await container.read(
          myCompetitionsControllerProvider.future,
        );
        expect(
          before.firstWhere((p) => p.id == 'participation-1').isBookmarked,
          isTrue,
        );

        final notifier = container.read(
          myCompetitionsControllerProvider.notifier,
        );

        await notifier.toggleBookmark('participation-1');

        final afterFirst = container
            .read(myCompetitionsControllerProvider)
            .requireValue;
        final unbookmarked = afterFirst.firstWhere(
          (p) => p.id == 'participation-1',
        );
        expect(unbookmarked.isBookmarked, isFalse);
        // Status and the other records are untouched.
        expect(unbookmarked.status, ParticipationStatus.planned);
        expect(afterFirst.where((p) => p.isBookmarked), isEmpty);

        await notifier.toggleBookmark('participation-1');

        final afterSecond = container
            .read(myCompetitionsControllerProvider)
            .requireValue;
        expect(
          afterSecond.firstWhere((p) => p.id == 'participation-1').isBookmarked,
          isTrue,
          reason: 'toggling twice must restore the original flag',
        );
        expect(afterSecond.where((p) => p.isBookmarked), hasLength(1));

        expect(fake.setBookmarkCalls, hasLength(2));
        expect(fake.setBookmarkCalls.first.$1, 'participation-1');
        expect(fake.setBookmarkCalls.first.$2, isFalse);
        expect(fake.setBookmarkCalls.last.$1, 'participation-1');
        expect(fake.setBookmarkCalls.last.$2, isTrue);
        expect(fake.calls, <String>[
          'fetchParticipations',
          'setBookmark(participation-1, false)',
          'setBookmark(participation-1, true)',
        ]);
      },
    );

    test('does nothing at all for an unknown id', () async {
      final fake = _FakeMyCompetitionsRepository();
      final container = _createContainer(fake);
      final before = await container.read(
        myCompetitionsControllerProvider.future,
      );

      await container
          .read(myCompetitionsControllerProvider.notifier)
          .toggleBookmark('participation-999');

      final after = container
          .read(myCompetitionsControllerProvider)
          .requireValue;
      expect(
        after.map((p) => p.isBookmarked).toList(),
        before.map((p) => p.isBookmarked).toList(),
      );
      expect(fake.setBookmarkCalls, isEmpty);
      expect(fake.calls, <String>['fetchParticipations']);
    });

    test(
      'propagates a repository failure and keeps the previous flag',
      () async {
        final fake = _FakeMyCompetitionsRepository(throwOnSetBookmark: true);
        final container = _createContainer(fake);
        await container.read(myCompetitionsControllerProvider.future);

        await expectLater(
          container
              .read(myCompetitionsControllerProvider.notifier)
              .toggleBookmark('participation-1'),
          throwsA(isA<_FakeRepositoryException>()),
        );

        final state = container.read(myCompetitionsControllerProvider);
        expect(state.hasError, isFalse);
        expect(
          state.requireValue
              .firstWhere((p) => p.id == 'participation-1')
              .isBookmarked,
          isTrue,
        );
      },
    );

    test('ignores a repeat tap while a toggle for the same id is already in flight', () async {
      final fake = _FakeMyCompetitionsRepository();
      final container = _createContainer(fake);
      final before = await container.read(
        myCompetitionsControllerProvider.future,
      );
      expect(
        before.firstWhere((p) => p.id == 'participation-2').isBookmarked,
        isFalse,
        reason: 'participation-2 starts unbookmarked',
      );

      final notifier = container.read(
        myCompetitionsControllerProvider.notifier,
      );
      final gate = Completer<void>();
      fake.setBookmarkGate = gate;

      // Neither future is awaited yet: the first toggle is parked on the
      // gate, so its per-id in-flight guard is still set when the repeat tap
      // arrives.
      final firstToggle = notifier.toggleBookmark('participation-2');
      final secondToggle = notifier.toggleBookmark('participation-2');

      // Deterministic: the fake logs the call before it suspends on the
      // gate, so a leaky guard would already show two calls here.
      expect(gate.isCompleted, isFalse);
      expect(fake.setBookmarkCallCount, 1);

      gate.complete();
      await firstToggle;
      await secondToggle;

      final after = container
          .read(myCompetitionsControllerProvider)
          .requireValue;
      expect(
        after.firstWhere((p) => p.id == 'participation-2').isBookmarked,
        isTrue,
        reason: 'exactly one flip: false -> true',
      );
      expect(
        after.where((p) => p.isBookmarked),
        hasLength(2),
        reason: 'only the toggled record gained a bookmark',
      );
      expect(
        after.firstWhere((p) => p.id == 'participation-2').status,
        ParticipationStatus.preparing,
        reason: 'a bookmark toggle never touches the status',
      );
      expect(fake.setBookmarkCallCount, 1);
      expect(fake.calls, <String>[
        'fetchParticipations',
        'setBookmark(participation-2, true)',
      ]);
    });

    test(
      'keeps a status change that landed while the toggle was in flight',
      () async {
        final fake = _FakeMyCompetitionsRepository();
        final container = _createContainer(fake);
        await container.read(myCompetitionsControllerProvider.future);

        final notifier = container.read(
          myCompetitionsControllerProvider.notifier,
        );
        final gate = Completer<void>();
        fake.setBookmarkGate = gate;

        // Toggle participation-2 (preparing, unbookmarked) and park it.
        final toggle = notifier.toggleBookmark('participation-2');
        expect(fake.setBookmarkCallCount, 1);
        expect(gate.isCompleted, isFalse);

        // While the bookmark write is in flight the status of the very same
        // participation changes; the fake applies it instantly.
        await notifier.updateStatus(
          'participation-2',
          ParticipationStatus.completed,
        );
        expect(
          container
              .read(myCompetitionsControllerProvider)
              .requireValue
              .firstWhere((p) => p.id == 'participation-2')
              .status,
          ParticipationStatus.completed,
        );

        gate.complete();
        await toggle;

        final updated = container
            .read(myCompetitionsControllerProvider)
            .requireValue
            .firstWhere((p) => p.id == 'participation-2');
        expect(
          updated.status,
          ParticipationStatus.completed,
          reason: 'the post-await re-read must not revert the status change',
        );
        expect(
          updated.isBookmarked,
          isTrue,
          reason: 'the toggle itself must still be published',
        );
        expect(
          container.read(
            participationCountByStatusProvider(ParticipationStatus.completed),
          ),
          2,
        );
        expect(container.read(activeParticipationCountProvider), 2);
        expect(fake.setBookmarkCalls.single.$1, 'participation-2');
        expect(fake.setBookmarkCalls.single.$2, isTrue);
        expect(fake.calls, <String>[
          'fetchParticipations',
          'setBookmark(participation-2, true)',
          'updateStatus(participation-2, completed)',
        ]);
      },
    );

    test('merges the toggle into the latest state when the item started bookmarked', () async {
      final fake = _FakeMyCompetitionsRepository();
      final container = _createContainer(fake);
      await container.read(myCompetitionsControllerProvider.future);

      final notifier = container.read(
        myCompetitionsControllerProvider.notifier,
      );
      final gate = Completer<void>();
      fake.setBookmarkGate = gate;

      // participation-1 starts bookmarked, so the toggle unbookmarks it.
      final toggle = notifier.toggleBookmark('participation-1');
      expect(fake.setBookmarkCallCount, 1);

      await notifier.updateStatus(
        'participation-1',
        ParticipationStatus.completed,
      );

      gate.complete();
      await toggle;

      final updated = container
          .read(myCompetitionsControllerProvider)
          .requireValue
          .firstWhere((p) => p.id == 'participation-1');
      expect(updated.isBookmarked, isFalse);
      expect(
        updated.status,
        ParticipationStatus.completed,
        reason: 'the bookmark publish must not roll the status back',
      );
      expect(updated.competitionName, 'GEMASTIK XIX 2026');
      expect(fake.setBookmarkCalls.single.$1, 'participation-1');
      expect(fake.setBookmarkCalls.single.$2, isFalse);
    });

    test(
      'propagates a failure, keeps the flag and releases the in-flight guard',
      () async {
        final fake = _FakeMyCompetitionsRepository(throwOnSetBookmark: true);
        final container = _createContainer(fake);
        await container.read(myCompetitionsControllerProvider.future);

        final notifier = container.read(
          myCompetitionsControllerProvider.notifier,
        );

        await expectLater(
          notifier.toggleBookmark('participation-1'),
          throwsA(isA<_FakeRepositoryException>()),
        );

        final afterFailure = container
            .read(myCompetitionsControllerProvider)
            .requireValue;
        expect(
          afterFailure
              .firstWhere((p) => p.id == 'participation-1')
              .isBookmarked,
          isTrue,
          reason: 'a failed write must leave the published flag untouched',
        );
        expect(fake.setBookmarkCallCount, 1);

        // The guard is cleared in a `finally`: were it leaked, this retry
        // would silently no-op and never reach the repository again.
        fake.throwOnSetBookmark = false;
        await notifier.toggleBookmark('participation-1');

        final afterRetry = container
            .read(myCompetitionsControllerProvider)
            .requireValue;
        expect(
          afterRetry.firstWhere((p) => p.id == 'participation-1').isBookmarked,
          isFalse,
          reason: 'the retry must actually flip the flag',
        );
        expect(fake.setBookmarkCallCount, 2);
        expect(fake.setBookmarkCalls.map((call) => call.$2).toList(), <bool>[
          false,
          false,
        ]);
        expect(fake.calls, <String>[
          'fetchParticipations',
          'setBookmark(participation-1, false)',
          'setBookmark(participation-1, false)',
        ]);
      },
    );
  });

  group('MyCompetitionsController.refresh', () {
    test(
      'recovers from a failed fetch: AsyncError becomes AsyncData',
      () async {
        final fake = _FakeMyCompetitionsRepository(failFirstFetch: true);
        final container = _createContainer(fake);

        await expectLater(
          container.read(myCompetitionsControllerProvider.future),
          throwsA(isA<_FakeRepositoryException>()),
        );
        expect(
          container.read(myCompetitionsControllerProvider).hasError,
          isTrue,
        );
        expect(fake.fetchCount, 1);

        await container
            .read(myCompetitionsControllerProvider.notifier)
            .refresh();

        final state = container.read(myCompetitionsControllerProvider);
        expect(state.hasError, isFalse);
        expect(state.isLoading, isFalse);
        expect(state.requireValue, hasLength(4));
        expect(container.read(activeParticipationCountProvider), 3);
        expect(fake.fetchCount, 2);
      },
    );

    test('a one-shot fetch failure surfaces as AsyncError, the next refresh recovers', () async {
      final fake = _FakeMyCompetitionsRepository();
      final container = _createContainer(fake);
      await container.read(myCompetitionsControllerProvider.future);
      final notifier = container.read(
        myCompetitionsControllerProvider.notifier,
      );

      fake.failNextFetchOnce();
      await notifier.refresh();

      final failed = container.read(myCompetitionsControllerProvider);
      expect(failed.hasError, isTrue);
      expect(failed.error, isA<_FakeRepositoryException>());
      expect(failed.isLoading, isFalse);

      await notifier.refresh();

      final recovered = container.read(myCompetitionsControllerProvider);
      expect(recovered.hasError, isFalse);
      expect(recovered.requireValue, hasLength(4));
      expect(container.read(activeParticipationCountProvider), 3);
      expect(fake.fetchCount, 3);
    });

    test(
      'publishes a loading state while in flight, then the fresh data',
      () async {
        final fake = _FakeMyCompetitionsRepository();
        final container = _createContainer(fake);
        await container.read(myCompetitionsControllerProvider.future);

        final observed = <AsyncValue<List<CompetitionParticipation>>>[];
        final subscription = container.listen(
          myCompetitionsControllerProvider,
          (_, next) => observed.add(next),
        );
        addTearDown(subscription.close);

        final gate = Completer<void>();
        fake.fetchGate = gate;

        final refreshFuture = container
            .read(myCompetitionsControllerProvider.notifier)
            .refresh();

        // refresh() publishes loading synchronously, before the gated fetch
        // resolves, so this assertion is deterministic.
        expect(
          container.read(myCompetitionsControllerProvider).isLoading,
          isTrue,
        );
        expect(gate.isCompleted, isFalse);
        expect(observed, isNotEmpty);
        expect(observed.map((state) => state.isLoading), contains(true));
        expect(fake.fetchCount, 2);

        gate.complete();
        await refreshFuture;

        final settled = container.read(myCompetitionsControllerProvider);
        expect(settled.isLoading, isFalse);
        expect(settled.hasError, isFalse);
        expect(settled.requireValue, hasLength(4));
        expect(settled.requireValue.map((p) => p.id).toList(), <String>[
          'participation-1',
          'participation-2',
          'participation-3',
          'participation-4',
        ]);
        expect(observed.last.isLoading, isFalse);
        expect(observed.last.hasError, isFalse);
        expect(observed.last.requireValue, hasLength(4));
      },
    );
  });

  group('MyCompetitionsController error handling', () {
    test(
      'exposes AsyncError and zeroed counts when the first fetch fails',
      () async {
        final fake = _FakeMyCompetitionsRepository(throwOnFetch: true);
        final container = _createContainer(fake);

        await expectLater(
          container.read(myCompetitionsControllerProvider.future),
          throwsA(isA<_FakeRepositoryException>()),
        );

        final state = container.read(myCompetitionsControllerProvider);
        expect(state.hasError, isTrue);
        expect(state.isLoading, isFalse);
        expect(state.error, isA<_FakeRepositoryException>());
        expect(state.stackTrace, isNotNull);
        expect(state.valueOrNull, isNull);

        expect(
          container.read(
            participationCountByStatusProvider(ParticipationStatus.planned),
          ),
          0,
        );
        expect(
          container.read(
            participationCountByStatusProvider(ParticipationStatus.completed),
          ),
          0,
        );
        expect(container.read(activeParticipationCountProvider), 0);
        expect(fake.fetchCount, 1);
      },
    );
  });
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/// Creates a [ProviderContainer] wired to [repository] and disposes it on
/// teardown.
ProviderContainer _createContainer(MyCompetitionsRepository repository) {
  final container = ProviderContainer(
    overrides: <Override>[
      myCompetitionsRepositoryProvider.overrideWithValue(repository),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

/// Mirrors the shipped mock's seed data: four participations, one per status,
/// ids `participation-1`..`participation-4`, every `posterUrl` `null` and only
/// `participation-1` bookmarked.
List<CompetitionParticipation> _seedParticipations() {
  return <CompetitionParticipation>[
    CompetitionParticipation(
      id: 'participation-1',
      userId: 'user-1',
      competitionId: 'competition-1',
      competitionName: 'GEMASTIK XIX 2026',
      status: ParticipationStatus.planned,
      date: DateTime(2026, 11, 15),
      mode: CompetitionMode.online,
      isBookmarked: true,
    ),
    CompetitionParticipation(
      id: 'participation-2',
      userId: 'user-1',
      competitionId: 'competition-2',
      competitionName: 'Telkom University Innovation Challenge',
      status: ParticipationStatus.preparing,
      date: DateTime(2026, 12, 5),
      mode: CompetitionMode.offline,
    ),
    CompetitionParticipation(
      id: 'participation-3',
      userId: 'user-1',
      competitionId: 'competition-3',
      competitionName: 'Indonesia Android Kejar — National Round',
      status: ParticipationStatus.registered,
      date: DateTime(2027, 1, 20),
      mode: CompetitionMode.hybrid,
    ),
    CompetitionParticipation(
      id: 'participation-4',
      userId: 'user-1',
      competitionId: 'competition-4',
      competitionName: 'PKM-KC 2026',
      status: ParticipationStatus.completed,
      date: DateTime(2026, 8, 10),
    ),
  ];
}

/// Thrown by [_FakeMyCompetitionsRepository] to exercise the failure paths.
class _FakeRepositoryException implements Exception {
  const _FakeRepositoryException([
    this.message = 'Simulated repository failure',
  ]);

  final String message;

  @override
  String toString() => '_FakeRepositoryException: $message';
}

/// Hand-rolled test double for [MyCompetitionsRepository].
///
/// Records every call, serves an in-memory store, runs with zero latency and
/// supports one-shot/permanent failure modes plus deterministic gates that keep
/// a fetch or a bookmark write pending until a completer is released.
class _FakeMyCompetitionsRepository implements MyCompetitionsRepository {
  _FakeMyCompetitionsRepository({
    List<CompetitionParticipation>? seed,
    this.throwOnFetch = false,
    this.throwOnUpdateStatus = false,
    this.throwOnSetBookmark = false,
    bool failFirstFetch = false,
  }) : _participations = <String, CompetitionParticipation>{
         for (final participation in seed ?? _seedParticipations())
           participation.id: participation,
       },
       _failNextFetch = failFirstFetch;

  /// When `true`, every [fetchParticipations] call throws.
  final bool throwOnFetch;

  /// When `true`, every [updateStatus] call throws.
  final bool throwOnUpdateStatus;

  /// When `true`, every [setBookmark] call throws.
  ///
  /// Mutable (unlike the fetch/status flags) so a test can clear it after the
  /// first failure and prove the controller's in-flight guard was released.
  bool throwOnSetBookmark;

  /// When set, [fetchParticipations] stays pending until this completer
  /// completes — used to observe the in-flight loading state deterministically.
  Completer<void>? fetchGate;

  /// When set, [setBookmark] stays pending until this completer completes —
  /// used to observe the per-id in-flight guard deterministically.
  Completer<void>? setBookmarkGate;

  bool _failNextFetch;

  final Map<String, CompetitionParticipation> _participations;

  /// Ordered log of method invocations, e.g. `setBookmark(id, true)`.
  final List<String> calls = <String>[];

  /// Ordered log of [updateStatus] arguments.
  final List<(String id, ParticipationStatus status)> updateStatusCalls =
      <(String, ParticipationStatus)>[];

  /// Ordered log of [setBookmark] arguments.
  final List<(String id, bool bookmarked)> setBookmarkCalls =
      <(String, bool)>[];

  /// Number of [fetchParticipations] invocations.
  int fetchCount = 0;

  /// Number of [setBookmark] invocations (the ordered log lives in
  /// [setBookmarkCalls]).
  int setBookmarkCallCount = 0;

  /// Makes the next [fetchParticipations] call fail once, then recover.
  void failNextFetchOnce() {
    _failNextFetch = true;
  }

  @override
  Future<List<CompetitionParticipation>> fetchParticipations() async {
    calls.add('fetchParticipations');
    fetchCount += 1;

    final gate = fetchGate;
    if (gate != null) {
      await gate.future;
    }
    await Future<void>.delayed(Duration.zero);

    if (_failNextFetch) {
      _failNextFetch = false;
      throw const _FakeRepositoryException('Simulated fetch failure');
    }
    if (throwOnFetch) {
      throw const _FakeRepositoryException('Simulated fetch failure');
    }
    return List<CompetitionParticipation>.unmodifiable(_participations.values);
  }

  @override
  Future<void> updateStatus(
    String participationId,
    ParticipationStatus newStatus,
  ) async {
    calls.add('updateStatus($participationId, ${newStatus.name})');
    updateStatusCalls.add((participationId, newStatus));
    await Future<void>.delayed(Duration.zero);

    if (throwOnUpdateStatus) {
      throw const _FakeRepositoryException('Simulated status update failure');
    }
    final participation = _participations[participationId];
    if (participation == null) {
      return;
    }
    _participations[participationId] = participation.copyWith(
      status: newStatus,
    );
  }

  @override
  Future<void> setBookmark(String participationId, bool bookmarked) async {
    calls.add('setBookmark($participationId, $bookmarked)');
    setBookmarkCalls.add((participationId, bookmarked));
    setBookmarkCallCount += 1;

    final gate = setBookmarkGate;
    if (gate != null) {
      await gate.future;
    }
    await Future<void>.delayed(Duration.zero);

    if (throwOnSetBookmark) {
      throw const _FakeRepositoryException('Simulated bookmark failure');
    }
    final participation = _participations[participationId];
    if (participation == null) {
      return;
    }
    _participations[participationId] = participation.copyWith(
      isBookmarked: bookmarked,
    );
  }
}
