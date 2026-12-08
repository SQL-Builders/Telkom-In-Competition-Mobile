/// Regression tests for the Deadline Reminder screen's loading gate.
///
/// The gate exists so the user can never toggle + Save the *default OFF*
/// state while the saved reminder is still being fetched: that would silently
/// overwrite (or cancel) an already-saved reminder.
///
/// Harness notes:
/// * [FakeDeadlineNotificationService] is reused from
///   `deadline_reminder_fakes.dart`; the reminder repository is a local double
///   whose `fetchReminder` stays pending until the test completes its
///   [Completer], so the gate window is fully controllable.
/// * The screen is pumped directly (`MaterialApp(home: ...)`): the gate window
///   has no navigation contract, so no router (and no `context.pop`) is needed.
/// * Every test completes the gate before it ends, so no provider is left
///   pending when the widget tree is torn down.
library;

import 'dart:async';

import 'package:app/core/notifications/deadline_notification_service.dart';
import 'package:app/features/explore/presentation/widgets/competition_card.dart';
import 'package:app/features/my_competitions/data/deadline_reminder_repository.dart';
import 'package:app/features/my_competitions/data/my_competitions_repository.dart';
import 'package:app/features/my_competitions/domain/competition_participation.dart';
import 'package:app/features/my_competitions/domain/deadline_reminder.dart';
import 'package:app/features/my_competitions/presentation/providers/deadline_reminder_providers.dart';
import 'package:app/features/my_competitions/presentation/providers/my_competitions_providers.dart';
import 'package:app/features/my_competitions/presentation/screen/deadline_reminder_screen.dart';
import 'package:app/features/my_competitions/presentation/widgets/deadline_reminder_bottom_actions.dart';
import 'package:app/features/my_competitions/presentation/widgets/reminder_toggle_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'deadline_reminder_fakes.dart';

// ---------------------------------------------------------------------------
// Constants and fixtures
// ---------------------------------------------------------------------------

/// Competition id of the fixture participation.
const String _competitionId = 'ui-ux-2026';

/// The single participation the screen resolves while the reminder is pending.
CompetitionParticipation _participation() {
  return CompetitionParticipation(
    id: 'participation-1',
    userId: 'user-1',
    competitionId: _competitionId,
    title: 'Telkom UI/UX Design Challenge',
    // Empty string: the shared card renders its gradient placeholder.
    posterUrl: '',
    status: ParticipationStatus.planned,
    category: 'UI/UX Design',
    year: 2026,
    registrationDeadline: DateTime(2027, 1, 15),
  );
}

// ---------------------------------------------------------------------------
// Fakes
// ---------------------------------------------------------------------------

/// Minimal zero-latency [MyCompetitionsRepository] double.
class _FixtureParticipationsRepository implements MyCompetitionsRepository {
  @override
  Future<List<CompetitionParticipation>> fetchParticipations() async {
    return <CompetitionParticipation>[_participation()];
  }

  @override
  Future<void> updateStatus(
    String participationId,
    ParticipationStatus newStatus,
  ) async {}

  @override
  Future<void> setBookmark(String participationId, bool bookmarked) async {}
}

/// [DeadlineReminderRepository] double whose [fetchReminder] stays pending until
/// [gate] is completed, making the screen's loading gate observable.
class _GatedDeadlineReminderRepository implements DeadlineReminderRepository {
  _GatedDeadlineReminderRepository({this.saved});

  /// Reminder returned once [gate] completes; `null` models "nothing saved".
  final DeadlineReminder? saved;

  /// Completed by the test to release [fetchReminder].
  final Completer<void> gate = Completer<void>();

  /// Number of [fetchReminder] calls received.
  int fetchCallCount = 0;

  /// Number of [saveReminder] calls received; must stay `0` in every test.
  int saveCallCount = 0;

  @override
  Future<DeadlineReminder?> fetchReminder(String competitionId) async {
    fetchCallCount++;
    await gate.future;
    return saved;
  }

  @override
  Future<DeadlineReminder> saveReminder(DeadlineReminder reminder) async {
    saveCallCount++;
    return reminder;
  }
}

// ---------------------------------------------------------------------------
// Harness
// ---------------------------------------------------------------------------

/// Pumps the reminder screen with the fixture repository, the given reminder
/// repository and the notification fake injected.
Future<void> _pumpReminderScreen(
  WidgetTester tester, {
  required DeadlineReminderRepository reminderRepository,
}) {
  return tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        myCompetitionsRepositoryProvider.overrideWithValue(
          _FixtureParticipationsRepository(),
        ),
        deadlineReminderRepositoryProvider.overrideWithValue(
          reminderRepository,
        ),
        deadlineNotificationServiceProvider.overrideWithValue(
          FakeDeadlineNotificationService(),
        ),
      ],
      child: MaterialApp(
        home: DeadlineReminderScreen(competitionId: _competitionId),
      ),
    ),
  );
}

void main() {
  group('DeadlineReminderScreen loading gate', () {
    testWidgets(
      'a pending reminder fetch renders only the gate, then reveals the saved '
      'editor',
      (WidgetTester tester) async {
        final reminderRepository = _GatedDeadlineReminderRepository(
          saved: DeadlineReminder(
            competitionId: _competitionId,
            enabled: true,
            daysBefore: 7,
            savedAt: DateTime.now(),
          ),
        );

        await _pumpReminderScreen(
          tester,
          reminderRepository: reminderRepository,
        );

        // One frame resolves the zero-latency participations while the reminder
        // fetch stays pending.
        await tester.pump();

        expect(reminderRepository.fetchCallCount, 1);
        expect(
          find.widgetWithText(AppBar, 'Deadline Reminder'),
          findsOneWidget,
        );
        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        // The editor is gated away entirely: no toggle, no cached card and no
        // save action can be reached while the reminder state is unknown.
        expect(find.byType(ReminderToggleCard), findsNothing);
        expect(find.byType(Switch), findsNothing);
        expect(find.byType(CompetitionCard), findsNothing);
        expect(find.byType(DeadlineReminderBottomActions), findsNothing);

        // Nothing was written while the gate was closed.
        expect(reminderRepository.saveCallCount, 0);
        expect(tester.takeException(), isNull);

        // Releasing the fetch resolves the editor with the *saved* setting, not
        // the default OFF state.
        reminderRepository.gate.complete();
        await tester.pumpAndSettle();

        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.byType(ReminderToggleCard), findsOneWidget);
        expect(find.byType(Switch), findsOneWidget);
        expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
        expect(find.byType(CompetitionCard), findsOneWidget);
        expect(find.byType(DeadlineReminderBottomActions), findsOneWidget);
        expect(find.text('Save Reminder'), findsOneWidget);
        expect(reminderRepository.saveCallCount, 0);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'no Save action is reachable while the reminder fetch is pending',
      (WidgetTester tester) async {
        final reminderRepository = _GatedDeadlineReminderRepository();

        await _pumpReminderScreen(
          tester,
          reminderRepository: reminderRepository,
        );
        await tester.pump();

        expect(reminderRepository.gate.isCompleted, isFalse);
        expect(find.text('Save Reminder'), findsNothing);
        expect(find.text('Save'), findsNothing);
        expect(find.byType(DeadlineReminderBottomActions), findsNothing);
        expect(find.byType(FilledButton), findsNothing);
        expect(reminderRepository.saveCallCount, 0);

        // Completing the gate still preserves the zero-write guarantee: the
        // editor appears, but only an explicit Save may write.
        reminderRepository.gate.complete();
        await tester.pumpAndSettle();

        expect(find.text('Save Reminder'), findsOneWidget);
        expect(reminderRepository.saveCallCount, 0);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
