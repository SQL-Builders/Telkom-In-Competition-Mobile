/// Widget tests for the full-screen "Deadline Reminder" screen.
///
/// Harness notes:
/// * The screen is pushed by a *local* [GoRouter] from a tiny launcher route
///   that mirrors the app's full-screen root-navigator route
///   (`parentNavigatorKey`); the global `appRouter` is never used because it
///   boots at `/splash` and schedules a 3-second timer.
/// * The launcher renders the awaited `DeadlineReminderSaveResult?` result, so
///   the save contract (the saved record plus whether a notification was
///   scheduled) is observable.
/// * [FakeMyCompetitionsRepository] is a minimal hand-rolled double: the fake
///   used by the Update Status suite lives inside a `_test.dart` file and is
///   therefore not importable, so only the behaviour this screen needs is
///   replicated here.
/// * [MockDeadlineReminderRepository] and [FakeDeadlineNotificationService]
///   are injected through their providers with zero latency; the same
///   instances stay in test scope so the upsert and scheduling contracts are
///   asserted directly. Reopening the screen reuses the same repository.
/// * Direct repository assertions run inside `tester.runAsync`: a bare `await`
///   of a repository future never advances the fake clock (only
///   `pump`/`pumpAndSettle` advance it), so `runAsync` executes the mock's
///   zero-duration `Future.delayed` in the real async zone instead.
library;

import 'package:app/core/notifications/deadline_notification_service.dart';
import 'package:app/features/explore/presentation/widgets/competition_card.dart';
import 'package:app/features/my_competitions/data/deadline_reminder_repository.dart';
import 'package:app/features/my_competitions/data/mock_deadline_reminder_repository.dart';
import 'package:app/features/my_competitions/data/my_competitions_repository.dart';
import 'package:app/features/my_competitions/domain/competition_participation.dart';
import 'package:app/features/my_competitions/domain/deadline_reminder.dart';
import 'package:app/features/my_competitions/presentation/providers/deadline_reminder_providers.dart';
import 'package:app/features/my_competitions/presentation/providers/my_competitions_providers.dart';
import 'package:app/features/my_competitions/presentation/screen/deadline_reminder_screen.dart';
import 'package:app/features/my_competitions/presentation/widgets/deadline_reminder_bottom_actions.dart';
import 'package:app/features/my_competitions/presentation/widgets/notification_permission_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'deadline_reminder_fakes.dart';

// ---------------------------------------------------------------------------
// Constants and fixtures
// ---------------------------------------------------------------------------

/// Competition id of the fixture participation.
const String _competitionId = 'ui-ux-2026';

/// Title of the fixture participation.
const String _fixtureTitle = 'Telkom UI/UX Design Challenge';

/// Sentinel default for the optional `registrationDeadline` of
/// [_participation] and [_fixtureRepository]: `null` is a meaningful override
/// (a competition without a registration deadline), and [DateTime] has no
/// const constructor to use as a discriminator.
const Object _defaultRegistrationDeadline = Object();

/// Builds the fixture participation the reminder screen configures.
///
/// Pass `registrationDeadline: null` to simulate a competition without a
/// registration deadline; every other value falls back to the fixed
/// 15 January 2027 deadline.
CompetitionParticipation _participation({
  String id = 'p1',
  String userId = 'u1',
  String competitionId = _competitionId,
  String title = _fixtureTitle,
  ParticipationStatus status = ParticipationStatus.planned,
  String? category = 'UI/UX Design',
  int? year = 2026,
  Object? registrationDeadline = _defaultRegistrationDeadline,
}) {
  final bool useDefaultDeadline = identical(
    registrationDeadline,
    _defaultRegistrationDeadline,
  );
  return CompetitionParticipation(
    id: id,
    userId: userId,
    competitionId: competitionId,
    title: title,
    // Empty string: the shared card then renders its trophy placeholder
    // instead of a network image.
    posterUrl: '',
    status: status,
    category: category,
    year: year,
    registrationDeadline: useDefaultDeadline
        ? DateTime(2027, 1, 15)
        : registrationDeadline as DateTime?,
  );
}

/// Repository double serving just the fixture participation.
FakeMyCompetitionsRepository _fixtureRepository({
  String title = _fixtureTitle,
  Object? registrationDeadline = _defaultRegistrationDeadline,
}) {
  return FakeMyCompetitionsRepository(
    items: <CompetitionParticipation>[
      _participation(title: title, registrationDeadline: registrationDeadline),
    ],
  );
}

/// Creates a zero-latency [MockDeadlineReminderRepository] so tests do not pay
/// the simulated network delay.
MockDeadlineReminderRepository _zeroLatencyReminderRepository() {
  return MockDeadlineReminderRepository(
    latency: Duration.zero,
    mutationLatency: Duration.zero,
  );
}

// ---------------------------------------------------------------------------
// Fake repository
// ---------------------------------------------------------------------------

/// Minimal hand-rolled [MyCompetitionsRepository] double.
///
/// The Update Status suite has its own per-file fake, but test files are not
/// importable, so only the behaviour this screen needs is replicated: serving
/// a fixed participation list through [fetchParticipations].
class FakeMyCompetitionsRepository implements MyCompetitionsRepository {
  FakeMyCompetitionsRepository({
    List<CompetitionParticipation> items = const <CompetitionParticipation>[],
  }) : items = List<CompetitionParticipation>.of(items);

  /// Mutable in-memory store returned by [fetchParticipations].
  final List<CompetitionParticipation> items;

  @override
  Future<List<CompetitionParticipation>> fetchParticipations() async {
    return List<CompetitionParticipation>.unmodifiable(items);
  }

  @override
  Future<void> updateStatus(
    String participationId,
    ParticipationStatus newStatus,
  ) async {
    final index = items.indexWhere((item) => item.id == participationId);
    if (index != -1) {
      items[index] = items[index].copyWith(status: newStatus);
    }
  }

  @override
  Future<void> setBookmark(String participationId, bool bookmarked) async {
    final index = items.indexWhere((item) => item.id == participationId);
    if (index != -1) {
      items[index] = items[index].copyWith(isBookmarked: bookmarked);
    }
  }
}

/// [DeadlineReminderRepository] double whose [saveReminder] always throws,
/// simulating a failed write: the screen must stay open so the user can retry.
class _ThrowingDeadlineReminderRepository
    implements DeadlineReminderRepository {
  @override
  Future<DeadlineReminder?> fetchReminder(String competitionId) async => null;

  @override
  Future<DeadlineReminder> saveReminder(DeadlineReminder reminder) async {
    throw StateError('Simulated save failure');
  }
}

/// [FakeDeadlineNotificationService] variant that can throw on each of the
/// three notification entry points, so the screen's defensive branches (read
/// fallback, busy-state reset, saved-without-notification) are exercised
/// directly. Every knob defaults to `false`, preserving the base fake's
/// behaviour.
class _ThrowingDeadlineNotificationService
    extends FakeDeadlineNotificationService {
  _ThrowingDeadlineNotificationService({
    super.permissionState,
    this.throwOnGetPermissionState = false,
    this.throwOnRequestPermission = false,
    this.throwOnScheduleReminder = false,
  });

  /// When `true`, [getPermissionState] throws instead of reporting a state.
  bool throwOnGetPermissionState;

  /// When `true`, [requestPermission] throws instead of prompting.
  bool throwOnRequestPermission;

  /// When `true`, [scheduleReminder] throws instead of scheduling.
  bool throwOnScheduleReminder;

  @override
  Future<NotificationPermissionState> getPermissionState() async {
    if (throwOnGetPermissionState) {
      throw StateError('Simulated permission read failure');
    }
    return super.getPermissionState();
  }

  @override
  Future<NotificationPermissionState> requestPermission() async {
    if (throwOnRequestPermission) {
      throw StateError('Simulated permission request failure');
    }
    return super.requestPermission();
  }

  @override
  Future<bool> scheduleReminder({
    required String competitionId,
    required String competitionTitle,
    required DateTime deadline,
    required int daysBefore,
  }) async {
    if (throwOnScheduleReminder) {
      throw StateError('Simulated scheduling failure');
    }
    return super.scheduleReminder(
      competitionId: competitionId,
      competitionTitle: competitionTitle,
      deadline: deadline,
      daysBefore: daysBefore,
    );
  }
}

// ---------------------------------------------------------------------------
// Harness
// ---------------------------------------------------------------------------

/// Launcher route of the local router: mirrors the production
/// `context.push<DeadlineReminderSaveResult>` call and renders the awaited
/// result (the saved reminder plus whether a notification was scheduled).
class _Launcher extends StatefulWidget {
  const _Launcher({required this.competitionId});

  /// Competition id the reminder route is opened for.
  final String competitionId;

  @override
  State<_Launcher> createState() => _LauncherState();
}

class _LauncherState extends State<_Launcher> {
  String _result = 'none';

  Future<void> _open() async {
    final result = await context.push<DeadlineReminderSaveResult>(
      '/my-competitions/${widget.competitionId}/deadline-reminder',
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _result = result == null
          ? 'none'
          : 'enabled=${result.reminder.enabled} '
                'daysBefore=${result.reminder.daysBefore} '
                'scheduled=${result.notificationScheduled}';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text('RESULT: $_result'),
            TextButton(onPressed: _open, child: const Text('OPEN')),
          ],
        ),
      ),
    );
  }
}

/// Pumps a [ProviderScope] with the fixture repository, the reminder
/// repository and the notification fake injected, plus a local [GoRouter]
/// whose `/launcher` route pushes the full-screen reminder route for
/// [competitionId] on the root navigator (exactly like the app's
/// `parentNavigatorKey`).
Future<void> _pumpDeadlineReminderFlow(
  WidgetTester tester, {
  required FakeMyCompetitionsRepository repository,
  required DeadlineReminderRepository reminderRepository,
  required FakeDeadlineNotificationService notificationService,
  String competitionId = _competitionId,
}) {
  final navigatorKey = GlobalKey<NavigatorState>(debugLabel: 'test-root');
  final router = GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: '/launcher',
    routes: <RouteBase>[
      GoRoute(
        path: '/launcher',
        builder: (BuildContext context, GoRouterState _) =>
            _Launcher(competitionId: competitionId),
      ),
      GoRoute(
        path: '/my-competitions/:competitionId/deadline-reminder',
        parentNavigatorKey: navigatorKey,
        builder: (BuildContext context, GoRouterState state) =>
            DeadlineReminderScreen(
              competitionId: state.pathParameters['competitionId']!,
            ),
      ),
    ],
  );

  return tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        myCompetitionsRepositoryProvider.overrideWithValue(repository),
        deadlineReminderRepositoryProvider.overrideWithValue(
          reminderRepository,
        ),
        deadlineNotificationServiceProvider.overrideWithValue(
          notificationService,
        ),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
}

/// Taps the launcher's OPEN button and settles the push transition.
Future<void> _openDeadlineReminderScreen(WidgetTester tester) async {
  expect(find.text('OPEN'), findsOneWidget);
  await tester.tap(find.text('OPEN'));
  await tester.pumpAndSettle();
}

/// The single reminder toggle [Switch] of the screen.
Switch _toggle(WidgetTester tester) =>
    tester.widget<Switch>(find.byType(Switch));

/// The reminder timing [SegmentedButton] of the screen.
SegmentedButton<int> _timing(WidgetTester tester) =>
    tester.widget<SegmentedButton<int>>(find.byType(SegmentedButton<int>));

/// The Save Reminder button inside the pinned bottom action bar.
Finder _saveAction() => find.descendant(
  of: find.byType(DeadlineReminderBottomActions),
  matching: find.byType(FilledButton),
);

/// Taps the pinned "Save Reminder" action and settles the pop transition.
Future<void> _tapSave(WidgetTester tester) async {
  final action = find.descendant(
    of: find.byType(DeadlineReminderBottomActions),
    matching: find.text('Save Reminder'),
  );
  expect(action, findsOneWidget);
  await tester.ensureVisible(action);
  await tester.pumpAndSettle();
  await tester.tap(action);
  await tester.pumpAndSettle();
}

/// Finds the exact [text] inside the notification permission card.
Finder _permissionText(String text) => find.descendant(
  of: find.byType(NotificationPermissionCard),
  matching: find.text(text),
);

/// Finds text containing [text] inside the notification permission card.
Finder _permissionTextContaining(String text) => find.descendant(
  of: find.byType(NotificationPermissionCard),
  matching: find.textContaining(text),
);

/// Scrolls the permission action into view, taps it and settles.
Future<void> _tapAllowNotifications(WidgetTester tester) async {
  final button = _permissionText('Allow notifications');
  expect(button, findsOneWidget);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  group('DeadlineReminderScreen', () {
    testWidgets(
      'renders app bar, competition card, toggle off and 3-day default',
      (WidgetTester tester) async {
        final fake = FakeDeadlineNotificationService();
        await _pumpDeadlineReminderFlow(
          tester,
          repository: _fixtureRepository(),
          reminderRepository: _zeroLatencyReminderRepository(),
          notificationService: fake,
        );
        await _openDeadlineReminderScreen(tester);

        expect(
          find.widgetWithText(AppBar, 'Deadline Reminder'),
          findsOneWidget,
        );
        expect(find.byType(CompetitionCard), findsOneWidget);
        expect(_toggle(tester).value, isFalse);
        expect(_timing(tester).selected, <int>{3});
        expect(find.text('1 day'), findsOneWidget);
        expect(find.text('3 days'), findsOneWidget);
        expect(find.text('1 week'), findsOneWidget);
        expect(_permissionText('Notifications are enabled.'), findsOneWidget);
        expect(fake.getPermissionStateCallCount, 1);
      },
    );

    testWidgets('timing options update the selection', (
      WidgetTester tester,
    ) async {
      await _pumpDeadlineReminderFlow(
        tester,
        repository: _fixtureRepository(),
        reminderRepository: _zeroLatencyReminderRepository(),
        notificationService: FakeDeadlineNotificationService(),
      );
      await _openDeadlineReminderScreen(tester);

      await tester.tap(find.text('1 day'));
      await tester.pumpAndSettle();
      expect(_timing(tester).selected, <int>{1});

      await tester.tap(find.text('1 week'));
      await tester.pumpAndSettle();
      expect(_timing(tester).selected, <int>{7});
    });

    testWidgets('hydrates a saved reminder', (WidgetTester tester) async {
      final reminderRepository = _zeroLatencyReminderRepository();
      await tester.runAsync(
        () => reminderRepository.saveReminder(
          DeadlineReminder(
            competitionId: _competitionId,
            enabled: true,
            daysBefore: 7,
            savedAt: DateTime.now(),
          ),
        ),
      );

      await _pumpDeadlineReminderFlow(
        tester,
        repository: _fixtureRepository(),
        reminderRepository: reminderRepository,
        notificationService: FakeDeadlineNotificationService(),
      );
      await _openDeadlineReminderScreen(tester);

      expect(_toggle(tester).value, isTrue);
      expect(_timing(tester).selected, <int>{7});
    });

    testWidgets('editing before save does not schedule or cancel', (
      WidgetTester tester,
    ) async {
      final fake = FakeDeadlineNotificationService();
      await _pumpDeadlineReminderFlow(
        tester,
        repository: _fixtureRepository(),
        reminderRepository: _zeroLatencyReminderRepository(),
        notificationService: fake,
      );
      await _openDeadlineReminderScreen(tester);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(_toggle(tester).value, isTrue);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(_toggle(tester).value, isFalse);

      expect(fake.scheduleCallCount, 0);
      expect(fake.cancelCallCount, 0);
    });

    testWidgets('permission row reflects the actual state and can request', (
      WidgetTester tester,
    ) async {
      final fake = FakeDeadlineNotificationService(
        permissionState: NotificationPermissionState.notDetermined,
        requestResult: NotificationPermissionState.granted,
      );
      await _pumpDeadlineReminderFlow(
        tester,
        repository: _fixtureRepository(),
        reminderRepository: _zeroLatencyReminderRepository(),
        notificationService: fake,
      );
      await _openDeadlineReminderScreen(tester);

      expect(
        _permissionText('Allow notifications to receive deadline reminders.'),
        findsOneWidget,
      );
      expect(_permissionText('Allow notifications'), findsOneWidget);

      await _tapAllowNotifications(tester);

      expect(fake.requestPermissionCallCount, 1);
      expect(_permissionText('Notifications are enabled.'), findsOneWidget);
      expect(_permissionText('Allow notifications'), findsNothing);
    });

    testWidgets('denied permission request keeps the action and warns', (
      WidgetTester tester,
    ) async {
      final fake = FakeDeadlineNotificationService(
        permissionState: NotificationPermissionState.notDetermined,
        requestResult: NotificationPermissionState.denied,
      );
      await _pumpDeadlineReminderFlow(
        tester,
        repository: _fixtureRepository(),
        reminderRepository: _zeroLatencyReminderRepository(),
        notificationService: fake,
      );
      await _openDeadlineReminderScreen(tester);

      await _tapAllowNotifications(tester);

      expect(fake.requestPermissionCallCount, 1);
      expect(
        _permissionTextContaining('Notifications are disabled.'),
        findsOneWidget,
      );
      expect(_permissionText('Allow notifications'), findsOneWidget);
      expect(find.text('Notifications are still disabled.'), findsOneWidget);

      // Drain the SnackBar's auto-dismiss timer so none outlives the test.
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Notifications are still disabled.'), findsNothing);
    });

    testWidgets('a failing permission read falls back to not determined', (
      WidgetTester tester,
    ) async {
      await _pumpDeadlineReminderFlow(
        tester,
        repository: _fixtureRepository(),
        reminderRepository: _zeroLatencyReminderRepository(),
        notificationService: _ThrowingDeadlineNotificationService(
          throwOnGetPermissionState: true,
        ),
      );
      await _openDeadlineReminderScreen(tester);

      // The failed read resolves to not determined: the card never stays on
      // its loading state and still offers the request action.
      expect(
        _permissionText('Allow notifications to receive deadline reminders.'),
        findsOneWidget,
      );
      expect(_permissionText('Allow notifications'), findsOneWidget);
      expect(find.byType(DeadlineReminderScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a failing permission request still resets and warns', (
      WidgetTester tester,
    ) async {
      await _pumpDeadlineReminderFlow(
        tester,
        repository: _fixtureRepository(),
        reminderRepository: _zeroLatencyReminderRepository(),
        notificationService: _ThrowingDeadlineNotificationService(
          permissionState: NotificationPermissionState.notDetermined,
          throwOnRequestPermission: true,
        ),
      );
      await _openDeadlineReminderScreen(tester);

      await _tapAllowNotifications(tester);

      expect(find.text('Notifications are still disabled.'), findsOneWidget);
      // The busy state always resets: the action is tappable again.
      final requestButton = find.ancestor(
        of: _permissionText('Allow notifications'),
        matching: find.byType(TextButton),
      );
      expect(requestButton, findsOneWidget);
      expect(tester.widget<TextButton>(requestButton).onPressed, isNotNull);

      // Drain the SnackBar's auto-dismiss timer so none outlives the test.
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Notifications are still disabled.'), findsNothing);
    });

    testWidgets(
      'a failing schedule still saves and reports no notification scheduled',
      (WidgetTester tester) async {
        final reminderRepository = _zeroLatencyReminderRepository();
        await _pumpDeadlineReminderFlow(
          tester,
          repository: _fixtureRepository(),
          reminderRepository: reminderRepository,
          notificationService: _ThrowingDeadlineNotificationService(
            throwOnScheduleReminder: true,
          ),
        );
        await _openDeadlineReminderScreen(tester);

        await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();
        await _tapSave(tester);

        // The write itself succeeded; only the notification layer failed, so
        // the flow still pops with the saved configuration.
        expect(reminderRepository.debugEntryCount, 1);
        expect(find.byType(DeadlineReminderScreen), findsNothing);
        expect(
          find.text('RESULT: enabled=true daysBefore=3 scheduled=false'),
          findsOneWidget,
        );
        expect(find.text('Could not save the reminder.'), findsNothing);
      },
    );

    testWidgets('save enabled persists, schedules with right args and pops', (
      WidgetTester tester,
    ) async {
      final reminderRepository = _zeroLatencyReminderRepository();
      final fake = FakeDeadlineNotificationService();
      await _pumpDeadlineReminderFlow(
        tester,
        repository: _fixtureRepository(),
        reminderRepository: reminderRepository,
        notificationService: fake,
      );
      await _openDeadlineReminderScreen(tester);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1 week'));
      await tester.pumpAndSettle();
      expect(_timing(tester).selected, <int>{7});

      await _tapSave(tester);

      expect(reminderRepository.debugEntryCount, 1);
      final stored = await tester.runAsync(
        () => reminderRepository.fetchReminder(_competitionId),
      );
      expect(stored, isNotNull);
      expect(stored!.enabled, isTrue);
      expect(stored.daysBefore, 7);

      expect(fake.scheduleCallCount, 1);
      expect(fake.lastScheduledCompetitionId, _competitionId);
      expect(fake.lastScheduledTitle, _fixtureTitle);
      expect(fake.lastScheduledDeadline, DateTime(2027, 1, 15));
      expect(fake.lastScheduledDaysBefore, 7);
      expect(fake.cancelCallCount, 0);

      expect(find.byType(DeadlineReminderScreen), findsNothing);
      expect(
        find.text('RESULT: enabled=true daysBefore=7 scheduled=true'),
        findsOneWidget,
      );
    });

    testWidgets(
      'save with a past fire time reports no notification scheduled',
      (WidgetTester tester) async {
        final fake = FakeDeadlineNotificationService(scheduleResult: false);
        await _pumpDeadlineReminderFlow(
          tester,
          repository: _fixtureRepository(),
          reminderRepository: _zeroLatencyReminderRepository(),
          notificationService: fake,
        );
        await _openDeadlineReminderScreen(tester);

        await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();
        await _tapSave(tester);

        // The notification layer reports that the fire time is already past:
        // the setting is saved, but nothing was scheduled.
        expect(fake.scheduleCallCount, 1);
        expect(find.byType(DeadlineReminderScreen), findsNothing);
        expect(
          find.text('RESULT: enabled=true daysBefore=3 scheduled=false'),
          findsOneWidget,
        );
      },
    );

    testWidgets('denied permission does not block saving', (
      WidgetTester tester,
    ) async {
      final fake = FakeDeadlineNotificationService(
        permissionState: NotificationPermissionState.denied,
      );
      await _pumpDeadlineReminderFlow(
        tester,
        repository: _fixtureRepository(),
        reminderRepository: _zeroLatencyReminderRepository(),
        notificationService: fake,
      );
      await _openDeadlineReminderScreen(tester);

      expect(
        _permissionTextContaining('Notifications are disabled.'),
        findsOneWidget,
      );

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await _tapSave(tester);

      // The permission card is informational: saving and scheduling are never
      // gated on it.
      expect(fake.scheduleCallCount, 1);
      expect(
        find.text('RESULT: enabled=true daysBefore=3 scheduled=true'),
        findsOneWidget,
      );
    });

    testWidgets('enabled save without a registration deadline persists without '
        'scheduling', (WidgetTester tester) async {
      final reminderRepository = _zeroLatencyReminderRepository();
      final fake = FakeDeadlineNotificationService();
      await _pumpDeadlineReminderFlow(
        tester,
        repository: _fixtureRepository(registrationDeadline: null),
        reminderRepository: reminderRepository,
        notificationService: fake,
      );
      await _openDeadlineReminderScreen(tester);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await _tapSave(tester);

      expect(reminderRepository.debugEntryCount, 1);
      expect(fake.scheduleCallCount, 0);
      expect(fake.cancelCallCount, 0);
      expect(
        find.text('RESULT: enabled=true daysBefore=3 scheduled=false'),
        findsOneWidget,
      );
    });

    testWidgets('save disabled persists off and cancels', (
      WidgetTester tester,
    ) async {
      final reminderRepository = _zeroLatencyReminderRepository();
      final fake = FakeDeadlineNotificationService();
      await _pumpDeadlineReminderFlow(
        tester,
        repository: _fixtureRepository(),
        reminderRepository: reminderRepository,
        notificationService: fake,
      );
      await _openDeadlineReminderScreen(tester);

      await _tapSave(tester);

      expect(reminderRepository.debugEntryCount, 1);
      final stored = await tester.runAsync(
        () => reminderRepository.fetchReminder(_competitionId),
      );
      expect(stored, isNotNull);
      expect(stored!.enabled, isFalse);
      expect(fake.cancelCallCount, 1);
      expect(fake.cancelledIds, <String>[_competitionId]);
      expect(fake.scheduleCallCount, 0);
      expect(
        find.text('RESULT: enabled=false daysBefore=3 scheduled=false'),
        findsOneWidget,
      );
    });

    testWidgets('saving twice never duplicates', (WidgetTester tester) async {
      final reminderRepository = _zeroLatencyReminderRepository();
      final fake = FakeDeadlineNotificationService();
      await _pumpDeadlineReminderFlow(
        tester,
        repository: _fixtureRepository(),
        reminderRepository: reminderRepository,
        notificationService: fake,
      );
      await _openDeadlineReminderScreen(tester);

      // First save turns the reminder on and keeps the default 3-day timing.
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await _tapSave(tester);
      expect(reminderRepository.debugEntryCount, 1);

      // Reopen: the switch and the saved timing are hydrated before any local
      // edit happens.
      await _openDeadlineReminderScreen(tester);
      expect(_toggle(tester).value, isTrue);
      expect(_timing(tester).selected, <int>{3});

      // Change the timing and save again: the upsert replaces the entry
      // instead of adding a duplicate.
      await tester.tap(find.text('1 day'));
      await tester.pumpAndSettle();
      await _tapSave(tester);

      expect(reminderRepository.debugEntryCount, 1);
      final stored = await tester.runAsync(
        () => reminderRepository.fetchReminder(_competitionId),
      );
      expect(stored, isNotNull);
      expect(stored!.daysBefore, 1);
      expect(fake.cancelCallCount, 0);
      expect(fake.scheduleCallCount, 2);
      expect(
        find.text('RESULT: enabled=true daysBefore=1 scheduled=true'),
        findsOneWidget,
      );
    });

    testWidgets('in-flight save locks the controls and back', (
      WidgetTester tester,
    ) async {
      final reminderRepository = MockDeadlineReminderRepository(
        latency: Duration.zero,
        mutationLatency: const Duration(milliseconds: 300),
      );
      final fake = FakeDeadlineNotificationService();
      await _pumpDeadlineReminderFlow(
        tester,
        repository: _fixtureRepository(),
        reminderRepository: reminderRepository,
        notificationService: fake,
      );
      await _openDeadlineReminderScreen(tester);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(_toggle(tester).value, isTrue);

      final saveAction = find.descendant(
        of: find.byType(DeadlineReminderBottomActions),
        matching: find.text('Save Reminder'),
      );
      await tester.tap(saveAction);
      await tester.pump();

      // Every control is locked while the write is in flight.
      expect(_toggle(tester).onChanged, isNull);
      expect(_timing(tester).onSelectionChanged, isNull);
      expect(tester.widget<FilledButton>(_saveAction()).onPressed, isNull);

      // Back is blocked as well: `pageBack` only taps the button (it does not
      // advance the fake clock), so a single frame still shows the screen.
      await tester.pageBack();
      await tester.pump();
      expect(find.byType(DeadlineReminderScreen), findsOneWidget);

      // Completing the write pops with the saved result.
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(find.byType(DeadlineReminderScreen), findsNothing);
      expect(fake.scheduleCallCount, 1);
      expect(
        find.text('RESULT: enabled=true daysBefore=3 scheduled=true'),
        findsOneWidget,
      );
    });

    testWidgets('save failure keeps the screen open and warns', (
      WidgetTester tester,
    ) async {
      await _pumpDeadlineReminderFlow(
        tester,
        repository: _fixtureRepository(),
        reminderRepository: _ThrowingDeadlineReminderRepository(),
        notificationService: FakeDeadlineNotificationService(),
      );
      await _openDeadlineReminderScreen(tester);

      await _tapSave(tester);

      expect(find.text('Could not save the reminder.'), findsOneWidget);
      expect(find.byType(DeadlineReminderScreen), findsOneWidget);

      // Drain the SnackBar's auto-dismiss timer so none outlives the test.
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Could not save the reminder.'), findsNothing);
    });

    testWidgets('back without saving discards the edits', (
      WidgetTester tester,
    ) async {
      final reminderRepository = _zeroLatencyReminderRepository();
      final fake = FakeDeadlineNotificationService();
      await _pumpDeadlineReminderFlow(
        tester,
        repository: _fixtureRepository(),
        reminderRepository: reminderRepository,
        notificationService: fake,
      );
      await _openDeadlineReminderScreen(tester);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(_toggle(tester).value, isTrue);

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.byType(DeadlineReminderScreen), findsNothing);
      expect(find.text('RESULT: none'), findsOneWidget);
      expect(reminderRepository.debugEntryCount, 0);
      expect(fake.scheduleCallCount, 0);
      expect(fake.cancelCallCount, 0);
    });

    testWidgets('unknown competition id shows the not-found state', (
      WidgetTester tester,
    ) async {
      await _pumpDeadlineReminderFlow(
        tester,
        repository: _fixtureRepository(),
        reminderRepository: _zeroLatencyReminderRepository(),
        notificationService: FakeDeadlineNotificationService(),
        competitionId: 'missing-competition',
      );
      await _openDeadlineReminderScreen(tester);

      expect(find.text('Competition not found.'), findsOneWidget);
      expect(find.text('Save Reminder'), findsNothing);
    });

    testWidgets('small 360x640 screen scrolls without overflow', (
      WidgetTester tester,
    ) async {
      const longTitle =
          'National Digital Innovation Championship with an Extremely Long '
          'Multi-Stage Competition Name That Wraps Across Several Lines';

      tester.view.physicalSize = const Size(360 * 3, 640 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await _pumpDeadlineReminderFlow(
        tester,
        repository: _fixtureRepository(title: longTitle),
        reminderRepository: _zeroLatencyReminderRepository(),
        notificationService: FakeDeadlineNotificationService(),
      );
      await _openDeadlineReminderScreen(tester);

      // Collected first so the scroll/layout assertions below run (and
      // report) before the final takeException() checks: a layout
      // regression still fails the test.
      final initialException = tester.takeException();

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      final scrollException = tester.takeException();

      // The Save Reminder action stays pinned inside the small viewport.
      final saveRect = tester.getRect(_saveAction());
      expect(saveRect.top, greaterThanOrEqualTo(0.0));
      expect(saveRect.bottom, lessThanOrEqualTo(640.0));

      expect(scrollException, isNull, reason: 'scrolling added a layout error');
      expect(
        initialException,
        isNull,
        reason: 'initial layout on a 360x640 screen',
      );
    });
  });
}
