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

/// The en dash (U+2013) used in the seeded team-size strings, e.g.
/// `2–3 members`.
const String _enDash = '\u2013';

/// The bullet (U+2022) used between the seeded prize placements, e.g.
/// `1st place ... • 2nd place ...`.
const String _bullet = '\u2022';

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
      expect(
        participations.every((p) => p.posterUrl == ''),
        isTrue,
        reason: "every seed uses '' so the poster-placeholder path is shown",
      );
      expect(
        participations.where((p) => p.isBookmarked).map((p) => p.id).toList(),
        <String>['participation-2'],
        reason: 'only the Preparing seed row is bookmarked (PRD §12.2)',
      );
      expect(participations[1].isBookmarked, isTrue);
      // PRD §12.2 example rows: titles, execution dates and modes.
      expect(participations.map((p) => p.title).toList(), <String>[
        'National UI/UX Design Competition',
        'Software Development Competition',
        'National Innovation Challenge',
        'National Data Science Competition',
      ]);
      expect(participations.map((p) => p.mode).toList(), <CompetitionMode>[
        CompetitionMode.online,
        CompetitionMode.offline,
        CompetitionMode.hybrid,
        CompetitionMode.offline,
      ]);
      expect(participations.map((p) => p.startDate).toList(), <DateTime>[
        DateTime(2026, 11, 10),
        DateTime(2026, 11, 20),
        DateTime(2026, 10, 15),
        DateTime(2026, 9, 5),
      ]);
      expect(participations.map((p) => p.endDate).toList(), <DateTime>[
        DateTime(2026, 11, 12),
        DateTime(2026, 11, 22),
        DateTime(2026, 10, 17),
        DateTime(2026, 9, 7),
      ]);
    });

    test('seeds the Competition Detail fields of every row', () async {
      final participations = await MockMyCompetitionsRepository(
        latency: Duration.zero,
        mutationLatency: Duration.zero,
      ).fetchParticipations();

      // Every seed is organized by the same university and leaves the
      // explicit registration status unset, so it is derived from a deadline.
      for (final participation in participations) {
        expect(
          participation.organizer,
          'Telkom University',
          reason: '${participation.id} must carry its organizer',
        );
        expect(
          participation.registrationStatus,
          isNull,
          reason: '${participation.id} must derive the status from a deadline',
        );
      }

      final planned = participations[0];
      expect(
        planned.description,
        'Dummy competition data for prototype demonstration.',
      );
      expect(planned.teamSize, '2${_enDash}3 members');
      expect(planned.prizePool, isNull);
      expect(planned.level, CompetitionLevel.national);
      expect(planned.level?.label, 'National');
      expect(planned.format, CompetitionFormat.team);
      expect(planned.format?.label, 'Team');
      expect(planned.registrationDeadline, DateTime(2026, 3, 28));

      final preparing = participations[1];
      expect(preparing.description, planned.description);
      expect(preparing.teamSize, '3${_enDash}5 members');
      expect(preparing.level, CompetitionLevel.national);
      expect(preparing.format, CompetitionFormat.team);
      expect(preparing.prizePool, 'IDR 10,000,000');
      expect(
        preparing.prizeDescription,
        '1st place IDR 5,000,000 $_bullet 2nd place IDR 3,000,000 '
        '$_bullet 3rd place IDR 2,000,000',
      );
      expect(preparing.registrationDeadline, DateTime(2026, 11, 15));

      final registered = participations[2];
      expect(registered.level, CompetitionLevel.international);
      expect(registered.level?.label, 'International');
      expect(registered.format, CompetitionFormat.individual);
      expect(registered.format?.label, 'Individual');
      expect(registered.teamSize, isNull);
      expect(registered.prizePool, 'IDR 25,000,000');
      expect(registered.registrationDeadline, DateTime(2026, 9, 30));

      final completed = participations[3];
      expect(completed.description, isNull);
      expect(completed.teamSize, '2 members');
      expect(completed.registrationDeadline, DateTime(2026, 8, 10));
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
      expect(updated.title, 'National UI/UX Design Competition');
      expect(updated.posterUrl, '');
      expect(updated.startDate, DateTime(2026, 11, 10));
      expect(updated.endDate, DateTime(2026, 11, 12));
      expect(updated.mode, CompetitionMode.online);
      expect(updated.category, 'UI/UX Design');
      expect(updated.year, 2026);
      expect(updated.isBookmarked, isFalse);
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

      // participation-2 is the seeded bookmark (PRD §12.2); unbookmark it...
      await repository.setBookmark('participation-2', false);
      // ...and bookmark a different row.
      await repository.setBookmark('participation-1', true);

      final participations = await repository.fetchParticipations();

      expect(
        participations.where((p) => p.isBookmarked).map((p) => p.id).toList(),
        <String>['participation-1'],
      );
      // The status is untouched by a bookmark change.
      expect(
        participations.firstWhere((p) => p.id == 'participation-2').status,
        ParticipationStatus.preparing,
      );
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
      expect(
        participations.where((p) => p.isBookmarked).map((p) => p.id).toList(),
        <String>['participation-2'],
      );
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
        expect(updated.title, 'National UI/UX Design Competition');
        expect(updated.isBookmarked, isFalse);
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
          isFalse,
        );

        final notifier = container.read(
          myCompetitionsControllerProvider.notifier,
        );

        await notifier.toggleBookmark('participation-1');

        final afterFirst = container
            .read(myCompetitionsControllerProvider)
            .requireValue;
        final bookmarked = afterFirst.firstWhere(
          (p) => p.id == 'participation-1',
        );
        expect(bookmarked.isBookmarked, isTrue);
        // Status and the other records are untouched.
        expect(bookmarked.status, ParticipationStatus.planned);
        expect(bookmarked.title, 'National UI/UX Design Competition');
        expect(
          afterFirst.where((p) => p.isBookmarked).map((p) => p.id).toList(),
          <String>['participation-1', 'participation-2'],
        );

        await notifier.toggleBookmark('participation-1');

        final afterSecond = container
            .read(myCompetitionsControllerProvider)
            .requireValue;
        expect(
          afterSecond.firstWhere((p) => p.id == 'participation-1').isBookmarked,
          isFalse,
          reason: 'toggling twice must restore the original flag',
        );
        expect(
          afterSecond.where((p) => p.isBookmarked).map((p) => p.id).toList(),
          <String>['participation-2'],
          reason: 'only the seeded bookmark survives the double toggle',
        );

        expect(fake.setBookmarkCalls, hasLength(2));
        expect(fake.setBookmarkCalls.first.$1, 'participation-1');
        expect(fake.setBookmarkCalls.first.$2, isTrue);
        expect(fake.setBookmarkCalls.last.$1, 'participation-1');
        expect(fake.setBookmarkCalls.last.$2, isFalse);
        expect(fake.calls, <String>[
          'fetchParticipations',
          'setBookmark(participation-1, true)',
          'setBookmark(participation-1, false)',
        ]);
      },
    );

    test('publishes the new flag optimistically before the write resolves '
        '(PRD §9.8)', () async {
      final fake = _FakeMyCompetitionsRepository();
      final container = _createContainer(fake);
      final before = await container.read(
        myCompetitionsControllerProvider.future,
      );
      expect(
        before.firstWhere((p) => p.id == 'participation-1').isBookmarked,
        isFalse,
      );

      final notifier = container.read(
        myCompetitionsControllerProvider.notifier,
      );
      final gate = Completer<void>();
      fake.setBookmarkGate = gate;

      // Deliberately NOT awaited: the optimistic flip has to be visible
      // while the repository write is still parked on the gate.
      final toggle = notifier.toggleBookmark('participation-1');

      expect(gate.isCompleted, isFalse);
      expect(fake.setBookmarkCallCount, 1);
      expect(
        container
            .read(myCompetitionsControllerProvider)
            .requireValue
            .firstWhere((p) => p.id == 'participation-1')
            .isBookmarked,
        isTrue,
        reason: 'PRD §9.8 demands an immediate optimistic update',
      );
      expect(
        container
            .read(myCompetitionsControllerProvider)
            .requireValue
            .where((p) => p.isBookmarked)
            .map((p) => p.id)
            .toList(),
        <String>['participation-1', 'participation-2'],
        reason: 'the optimistic flip is added on top of the seeded bookmark',
      );

      gate.complete();
      await toggle;

      final after = container
          .read(myCompetitionsControllerProvider)
          .requireValue;
      expect(
        after.firstWhere((p) => p.id == 'participation-1').isBookmarked,
        isTrue,
        reason: 'the successful write keeps the optimistic value',
      );
      expect(
        after.where((p) => p.isBookmarked).map((p) => p.id).toList(),
        <String>['participation-1', 'participation-2'],
      );
      expect(fake.setBookmarkCalls.single.$1, 'participation-1');
      expect(fake.setBookmarkCalls.single.$2, isTrue);
      expect(fake.calls, <String>[
        'fetchParticipations',
        'setBookmark(participation-1, true)',
      ]);
    });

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
          isFalse,
          reason:
              'PRD §9.8: the failed write reverts the optimistic flip, so the '
              'previous flag is preserved',
        );
        // The write that failed carried the optimistic value.
        expect(fake.setBookmarkCalls.single.$1, 'participation-1');
        expect(fake.setBookmarkCalls.single.$2, isTrue);
      },
    );

    test('reverts the optimistic flip on failure, propagates the error and '
        'releases the in-flight guard', () async {
      final fake = _FakeMyCompetitionsRepository(throwOnSetBookmark: true);
      final container = _createContainer(fake);
      await container.read(myCompetitionsControllerProvider.future);

      final notifier = container.read(
        myCompetitionsControllerProvider.notifier,
      );

      // Deliberately NOT awaited: the optimistic flip must land before the
      // failing write resolves (PRD §9.8).
      final failingToggle = notifier.toggleBookmark('participation-2');

      expect(fake.setBookmarkCallCount, 1);
      expect(
        container
            .read(myCompetitionsControllerProvider)
            .requireValue
            .firstWhere((p) => p.id == 'participation-2')
            .isBookmarked,
        isFalse,
        reason: 'the optimistic flip is published before the failure arrives',
      );

      await expectLater(
        failingToggle,
        throwsA(isA<_FakeRepositoryException>()),
      );

      final afterFailure = container
          .read(myCompetitionsControllerProvider)
          .requireValue;
      expect(
        afterFailure.firstWhere((p) => p.id == 'participation-2').isBookmarked,
        isTrue,
        reason: 'a failed write must revert the optimistic flip',
      );
      expect(
        afterFailure.where((p) => p.isBookmarked).map((p) => p.id).toList(),
        <String>['participation-2'],
        reason: 'the revert restores exactly the original flags',
      );
      expect(
        container.read(myCompetitionsControllerProvider).hasError,
        isFalse,
      );

      // The guard is released in a `finally`: were it leaked, this retry
      // would silently no-op and never reach the repository again.
      fake.throwOnSetBookmark = false;
      await notifier.toggleBookmark('participation-2');

      final afterRetry = container
          .read(myCompetitionsControllerProvider)
          .requireValue;
      expect(
        afterRetry.firstWhere((p) => p.id == 'participation-2').isBookmarked,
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
        'setBookmark(participation-2, false)',
        'setBookmark(participation-2, false)',
      ]);
    });

    test('ignores a repeat tap while a toggle for the same id is already in '
        'flight', () async {
      final fake = _FakeMyCompetitionsRepository();
      final container = _createContainer(fake);
      final before = await container.read(
        myCompetitionsControllerProvider.future,
      );
      expect(
        before.firstWhere((p) => p.id == 'participation-1').isBookmarked,
        isFalse,
        reason: 'participation-1 starts unbookmarked',
      );

      final notifier = container.read(
        myCompetitionsControllerProvider.notifier,
      );
      final gate = Completer<void>();
      fake.setBookmarkGate = gate;

      // Neither future is awaited yet: the first toggle is parked on the
      // gate, so its per-id in-flight guard is still set when the repeat tap
      // arrives.
      final firstToggle = notifier.toggleBookmark('participation-1');
      final secondToggle = notifier.toggleBookmark('participation-1');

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
        after.firstWhere((p) => p.id == 'participation-1').isBookmarked,
        isTrue,
        reason: 'exactly one flip: false -> true',
      );
      expect(
        after.where((p) => p.isBookmarked).map((p) => p.id).toList(),
        <String>['participation-1', 'participation-2'],
        reason: 'only the toggled record gained a bookmark',
      );
      expect(
        after.firstWhere((p) => p.id == 'participation-1').status,
        ParticipationStatus.planned,
        reason: 'a bookmark toggle never touches the status',
      );
      expect(fake.setBookmarkCallCount, 1);
      expect(fake.calls, <String>[
        'fetchParticipations',
        'setBookmark(participation-1, true)',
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

        // Toggle participation-2 (preparing, bookmarked) and park it.
        final toggle = notifier.toggleBookmark('participation-2');
        expect(fake.setBookmarkCallCount, 1);
        expect(gate.isCompleted, isFalse);
        expect(
          container
              .read(myCompetitionsControllerProvider)
              .requireValue
              .firstWhere((p) => p.id == 'participation-2')
              .isBookmarked,
          isFalse,
          reason: 'the optimistic flip lands before the write resolves',
        );

        // While the bookmark write is in flight the status of the very same
        // participation changes; the fake applies it instantly.
        await notifier.updateStatus(
          'participation-2',
          ParticipationStatus.completed,
        );
        final duringFlight = container
            .read(myCompetitionsControllerProvider)
            .requireValue
            .firstWhere((p) => p.id == 'participation-2');
        expect(duringFlight.status, ParticipationStatus.completed);
        expect(
          duringFlight.isBookmarked,
          isFalse,
          reason: 'the status update must not resurrect the bookmark',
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
          reason: 'the post-await merge must not revert the status change',
        );
        expect(
          updated.isBookmarked,
          isFalse,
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
        expect(fake.setBookmarkCalls.single.$2, isFalse);
        expect(fake.calls, <String>[
          'fetchParticipations',
          'setBookmark(participation-2, false)',
          'updateStatus(participation-2, completed)',
        ]);
      },
    );

    test('merges the toggle into the latest state when the item started '
        'bookmarked', () async {
      final fake = _FakeMyCompetitionsRepository();
      final container = _createContainer(fake);
      await container.read(myCompetitionsControllerProvider.future);

      final notifier = container.read(
        myCompetitionsControllerProvider.notifier,
      );
      final gate = Completer<void>();
      fake.setBookmarkGate = gate;

      // participation-2 starts bookmarked, so the toggle unbookmarks it.
      final toggle = notifier.toggleBookmark('participation-2');
      expect(fake.setBookmarkCallCount, 1);

      await notifier.updateStatus(
        'participation-2',
        ParticipationStatus.completed,
      );

      gate.complete();
      await toggle;

      final updated = container
          .read(myCompetitionsControllerProvider)
          .requireValue
          .firstWhere((p) => p.id == 'participation-2');
      expect(updated.isBookmarked, isFalse);
      expect(
        updated.status,
        ParticipationStatus.completed,
        reason: 'the bookmark publish must not roll the status back',
      );
      expect(updated.title, 'Software Development Competition');
      expect(fake.setBookmarkCalls.single.$1, 'participation-2');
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
          isFalse,
          reason: 'a failed write must leave the published flag reverted',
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
          isTrue,
          reason: 'the retry must actually flip the flag',
        );
        expect(fake.setBookmarkCallCount, 2);
        expect(fake.setBookmarkCalls.map((call) => call.$2).toList(), <bool>[
          true,
          true,
        ]);
        expect(fake.calls, <String>[
          'fetchParticipations',
          'setBookmark(participation-1, true)',
          'setBookmark(participation-1, true)',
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

    test('a one-shot fetch failure surfaces as AsyncError, the next refresh '
        'recovers', () async {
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

  group('competition detail enums', () {
    test('labels every CompetitionLevel', () {
      expect(
        CompetitionLevel.values.map((level) => level.label).toList(),
        <String>['Regional', 'National', 'International'],
      );
    });

    test('labels every CompetitionFormat', () {
      expect(
        CompetitionFormat.values.map((format) => format.label).toList(),
        <String>['Individual', 'Team'],
      );
    });

    test('labels every RegistrationStatus', () {
      expect(
        RegistrationStatus.values.map((status) => status.label).toList(),
        <String>['Open', 'Closed'],
      );
    });
  });

  group('CompetitionParticipation.registrationStatusAt', () {
    final now = DateTime(2026, 10, 28, 12);

    test('returns the explicit open status despite a past deadline', () {
      final participation = _participationWith(
        registrationStatus: RegistrationStatus.open,
        registrationDeadline: DateTime(2026, 1, 1),
      );

      expect(participation.registrationStatusAt(now), RegistrationStatus.open);
    });

    test('returns the explicit closed status despite a future deadline', () {
      final participation = _participationWith(
        registrationStatus: RegistrationStatus.closed,
        registrationDeadline: DateTime(2027, 1, 1),
      );

      expect(
        participation.registrationStatusAt(now),
        RegistrationStatus.closed,
      );
    });

    test('derives open from a deadline still in the future', () {
      final participation = _participationWith(
        registrationDeadline: DateTime(2026, 10, 29),
      );

      expect(participation.registrationStatusAt(now), RegistrationStatus.open);
    });

    test('derives closed from a deadline in the past', () {
      final participation = _participationWith(
        registrationDeadline: DateTime(2026, 10, 27),
      );

      expect(
        participation.registrationStatusAt(now),
        RegistrationStatus.closed,
      );
    });

    test('treats a deadline equal to now as closed', () {
      final participation = _participationWith(registrationDeadline: now);

      expect(
        participation.registrationStatusAt(now),
        RegistrationStatus.closed,
        reason: 'isAfter is strict, so an equal instant is not yet open',
      );
    });

    test('derives closed when there is no status and no deadline', () {
      final participation = _participationWith();

      expect(
        participation.registrationStatusAt(now),
        RegistrationStatus.closed,
      );
    });
  });

  group('MyCompetitionsController detail field preservation', () {
    test(
      'keeps every detail field when the status of participation-2 changes',
      () async {
        final fake = _FakeMyCompetitionsRepository();
        final container = _createContainer(fake);
        await container.read(myCompetitionsControllerProvider.future);

        await container
            .read(myCompetitionsControllerProvider.notifier)
            .updateStatus('participation-2', ParticipationStatus.completed);

        final updated = container
            .read(myCompetitionsControllerProvider)
            .requireValue
            .firstWhere((p) => p.id == 'participation-2');

        expect(updated.status, ParticipationStatus.completed);
        expect(updated.isBookmarked, isTrue);
        _expectDetailFieldsPreserved(updated);
      },
    );

    test(
      'keeps every detail field when the bookmark of participation-2 toggles',
      () async {
        final fake = _FakeMyCompetitionsRepository();
        final container = _createContainer(fake);
        await container.read(myCompetitionsControllerProvider.future);

        await container
            .read(myCompetitionsControllerProvider.notifier)
            .toggleBookmark('participation-2');

        final toggled = container
            .read(myCompetitionsControllerProvider)
            .requireValue
            .firstWhere((p) => p.id == 'participation-2');

        expect(toggled.isBookmarked, isFalse);
        expect(toggled.status, ParticipationStatus.preparing);
        _expectDetailFieldsPreserved(toggled);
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

/// Mirrors the shipped mock's seed data (PRD v1.0 §12.2): four participations,
/// one per status, ids `participation-1`..`participation-4`, every `posterUrl`
/// `''` and only `participation-2` bookmarked. The Competition Detail fields
/// (description, organizer, team size, prizes, registration deadline, format
/// and level) mirror the temporary mock in the data layer.
List<CompetitionParticipation> _seedParticipations() {
  return <CompetitionParticipation>[
    CompetitionParticipation(
      id: 'participation-1',
      userId: 'mock-user-1',
      competitionId: 'competition-1',
      title: 'National UI/UX Design Competition',
      posterUrl: '',
      status: ParticipationStatus.planned,
      startDate: DateTime(2026, 11, 10),
      endDate: DateTime(2026, 11, 12),
      mode: CompetitionMode.online,
      description: 'Dummy competition data for prototype demonstration.',
      organizer: 'Telkom University',
      teamSize: '2${_enDash}3 members',
      registrationDeadline: DateTime(2026, 3, 28),
      format: CompetitionFormat.team,
      level: CompetitionLevel.national,
    ),
    CompetitionParticipation(
      id: 'participation-2',
      userId: 'mock-user-1',
      competitionId: 'competition-2',
      title: 'Software Development Competition',
      posterUrl: '',
      status: ParticipationStatus.preparing,
      startDate: DateTime(2026, 11, 20),
      endDate: DateTime(2026, 11, 22),
      mode: CompetitionMode.offline,
      description: 'Dummy competition data for prototype demonstration.',
      organizer: 'Telkom University',
      teamSize: '3${_enDash}5 members',
      prizePool: 'IDR 10,000,000',
      prizeDescription:
          '1st place IDR 5,000,000 $_bullet 2nd place IDR 3,000,000 '
          '$_bullet 3rd place IDR 2,000,000',
      registrationDeadline: DateTime(2026, 11, 15),
      format: CompetitionFormat.team,
      level: CompetitionLevel.national,
      isBookmarked: true,
    ),
    CompetitionParticipation(
      id: 'participation-3',
      userId: 'mock-user-1',
      competitionId: 'competition-3',
      title: 'National Innovation Challenge',
      posterUrl: '',
      status: ParticipationStatus.registered,
      startDate: DateTime(2026, 10, 15),
      endDate: DateTime(2026, 10, 17),
      mode: CompetitionMode.hybrid,
      description: 'Dummy competition data for prototype demonstration.',
      organizer: 'Telkom University',
      prizePool: 'IDR 25,000,000',
      prizeDescription:
          '1st place IDR 15,000,000 $_bullet 2nd place IDR 6,000,000 '
          '$_bullet 3rd place IDR 4,000,000',
      registrationDeadline: DateTime(2026, 9, 30),
      format: CompetitionFormat.individual,
      level: CompetitionLevel.international,
    ),
    CompetitionParticipation(
      id: 'participation-4',
      userId: 'mock-user-1',
      competitionId: 'competition-4',
      title: 'National Data Science Competition',
      posterUrl: '',
      status: ParticipationStatus.completed,
      startDate: DateTime(2026, 9, 5),
      endDate: DateTime(2026, 9, 7),
      mode: CompetitionMode.offline,
      organizer: 'Telkom University',
      teamSize: '2 members',
      registrationDeadline: DateTime(2026, 8, 10),
      format: CompetitionFormat.team,
      level: CompetitionLevel.national,
    ),
  ];
}

/// A minimal participation for the registration-status derivation tests: only
/// the two registration fields are configurable, everything else is a stub.
CompetitionParticipation _participationWith({
  RegistrationStatus? registrationStatus,
  DateTime? registrationDeadline,
}) {
  return CompetitionParticipation(
    id: 'participation-x',
    userId: 'mock-user-1',
    competitionId: 'competition-x',
    title: 'Test Competition',
    status: ParticipationStatus.planned,
    registrationStatus: registrationStatus,
    registrationDeadline: registrationDeadline,
  );
}

/// Asserts that every Competition Detail field of the seeded
/// `participation-2` row survived the mutation that produced [participation].
void _expectDetailFieldsPreserved(CompetitionParticipation participation) {
  expect(
    participation.description,
    'Dummy competition data for prototype demonstration.',
  );
  expect(participation.organizer, 'Telkom University');
  expect(participation.teamSize, '3${_enDash}5 members');
  expect(participation.prizePool, 'IDR 10,000,000');
  expect(
    participation.prizeDescription,
    '1st place IDR 5,000,000 $_bullet 2nd place IDR 3,000,000 '
    '$_bullet 3rd place IDR 2,000,000',
  );
  expect(participation.registrationDeadline, DateTime(2026, 11, 15));
  expect(participation.format, CompetitionFormat.team);
  expect(participation.level, CompetitionLevel.national);
  expect(participation.registrationStatus, isNull);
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
  /// used to observe the per-id in-flight guard and the optimistic publish
  /// deterministically.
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
