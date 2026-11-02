/// Reproduction test for the "Remind me before deadline" card on Competition
/// Detail driven through the PRODUCTION route table.
///
/// Every other navigation test in this suite builds a LOCAL [GoRouter] that
/// mirrors production route placement, so the global `appRouter` in
/// `lib/app/router.dart` has never been exercised end-to-end. This file boots
/// the real app root ([TelkomInCompetition], which renders `MaterialApp.router`
/// with the real `appRouter`) and taps the REAL [DeadlineReminderCard]:
///
/// 1. `ProviderScope` injects a hand-rolled [FakeMyCompetitionsRepository]
///    (same pattern as competition_detail_screen_test.dart, but local to this
///    file), a zero-latency [MockDeadlineReminderRepository] and a
///    [FakeDeadlineNotificationService].
/// 2. The production router boots at `/splash`; the test navigates to
///    `/my-competitions/competition-1` right after the first frame so the
///    splash's 4500 ms timer is cancelled by `go()` disposing the screen.
/// 3. The card is scrolled into view before tapping, exactly like the local
///    router test.
///
/// If tapping the card fails here with a routing error, the production route
/// table has a bug; the test must not be weakened.
library;

import 'package:app/app/app.dart';
import 'package:app/app/router.dart';
import 'package:app/core/notifications/deadline_notification_service.dart';
import 'package:app/features/my_competitions/data/mock_deadline_reminder_repository.dart';
import 'package:app/features/my_competitions/data/my_competitions_repository.dart';
import 'package:app/features/my_competitions/domain/competition_participation.dart';
import 'package:app/features/my_competitions/presentation/providers/deadline_reminder_providers.dart';
import 'package:app/features/my_competitions/presentation/providers/my_competitions_providers.dart';
import 'package:app/features/my_competitions/presentation/screen/competition_detail_screen.dart';
import 'package:app/features/my_competitions/presentation/screen/deadline_reminder_screen.dart';
import 'package:app/features/my_competitions/presentation/widgets/deadline_reminder_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'deadline_reminder_fakes.dart';

// ---------------------------------------------------------------------------
// Fake repository (local copy of the pattern used by
// competition_detail_screen_test.dart; importing a _test library is not
// allowed).
// ---------------------------------------------------------------------------

/// Hand-rolled [MyCompetitionsRepository] double for widget tests.
class FakeMyCompetitionsRepository implements MyCompetitionsRepository {
  FakeMyCompetitionsRepository({
    List<CompetitionParticipation> items = const <CompetitionParticipation>[],
  }) : _items = List<CompetitionParticipation>.of(items);

  final List<CompetitionParticipation> _items;

  @override
  Future<List<CompetitionParticipation>> fetchParticipations() async {
    return List<CompetitionParticipation>.unmodifiable(
      List<CompetitionParticipation>.of(_items),
    );
  }

  @override
  Future<void> updateStatus(
    String participationId,
    ParticipationStatus newStatus,
  ) async {
    _replace(
      participationId,
      (participation) => participation.copyWith(status: newStatus),
    );
  }

  @override
  Future<void> setBookmark(String participationId, bool bookmarked) async {
    _replace(
      participationId,
      (participation) => participation.copyWith(isBookmarked: bookmarked),
    );
  }

  void _replace(
    String id,
    CompetitionParticipation Function(CompetitionParticipation) transform,
  ) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index != -1) {
      _items[index] = transform(_items[index]);
    }
  }
}

// ---------------------------------------------------------------------------
// Fixture
// ---------------------------------------------------------------------------

/// Builds a participation with realistic detail-screen fields and an open
/// registration deadline, so the Deadline Reminder flow has a schedulable
/// deadline.
CompetitionParticipation _participation({
  String id = 'participation-1',
  String competitionId = 'competition-1',
}) {
  return CompetitionParticipation(
    id: id,
    userId: 'user-1',
    competitionId: competitionId,
    title: 'Telkom UI/UX Design Challenge',
    status: ParticipationStatus.planned,
    category: 'UI/UX Design',
    year: 2026,
    description: 'A national design competition for students.',
    organizer: 'Telkom University',
    teamSize: '2–3 members',
    mode: CompetitionMode.online,
    format: CompetitionFormat.team,
    level: CompetitionLevel.national,
    registrationDeadline: DateTime.now().add(const Duration(days: 30)),
  );
}

// ---------------------------------------------------------------------------
// Test
// ---------------------------------------------------------------------------

void main() {
  testWidgets(
    'production router: deadline reminder card opens the Deadline Reminder screen',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            myCompetitionsRepositoryProvider.overrideWithValue(
              FakeMyCompetitionsRepository(
                items: <CompetitionParticipation>[_participation()],
              ),
            ),
            deadlineReminderRepositoryProvider.overrideWithValue(
              MockDeadlineReminderRepository(
                latency: Duration.zero,
                mutationLatency: Duration.zero,
              ),
            ),
            deadlineNotificationServiceProvider.overrideWithValue(
              FakeDeadlineNotificationService(),
            ),
          ],
          child: const TelkomInCompetition(),
        ),
      );

      // The production router boots at '/splash' (1800 ms entrance animation +
      // a 4500 ms timer). Navigating away immediately disposes the splash
      // screen, which cancels both, so the test ends with no pending timers.
      appRouter.go('/my-competitions/competition-1');
      await tester.pumpAndSettle();

      expect(find.byType(CompetitionDetailScreen), findsOneWidget);
      expect(find.text('Remind me before deadline'), findsOneWidget);
      expect(find.text('Set a reminder before the deadline.'), findsOneWidget);

      // Scroll the card into view first: tapping an offscreen widget is not a
      // real tap and must not be used to make this test pass.
      await tester.ensureVisible(find.byType(DeadlineReminderCard));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DeadlineReminderCard));
      await tester.pumpAndSettle();

      expect(find.byType(DeadlineReminderScreen), findsOneWidget);
      expect(find.text('Reminder timing'), findsOneWidget);

      // Backing out without saving pops `null`: the detail screen stays silent.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(CompetitionDetailScreen), findsOneWidget);
      expect(find.byType(DeadlineReminderScreen), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    },
  );
}
