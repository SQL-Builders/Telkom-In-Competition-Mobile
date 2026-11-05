/// Widget tests for the full-screen "Update Status" screen (Update Status
/// spec §3/§4/§9/§13).
///
/// Harness notes:
/// * [FakeMyCompetitionsRepository] is a hand-rolled double injected through
///   `myCompetitionsRepositoryProvider` (no mocktail dependency). It owns the
///   in-memory list, logs every `updateStatus` call (count, id, requested
///   status) and can hold a write in flight through `updateStatusGate` so the
///   "saving" UI state is observable on a single frame.
/// * The screen is pushed by a *local* [GoRouter] from a tiny launcher route,
///   mirroring the app's full-screen root-navigator route; the global
///   `appRouter` is never used because it boots at `/splash` and schedules a
///   3-second timer.
/// * Every test either sets no gate or completes its gate before the test
///   ends, so no pending future or timer outlives a test.
/// * Assertions use the spec copy verbatim and are scoped to a single widget
///   ([StatusSelectionCard], [CompetitionInformationCard], [StatusDisclaimer],
///   [UpdateStatusBottomActions]) because a label such as "Registered" appears
///   both as a status option and inside the information card's status badge.
library;

import 'dart:async';

import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/my_competitions/data/my_competitions_repository.dart';
import 'package:app/features/my_competitions/domain/competition_participation.dart';
import 'package:app/features/my_competitions/presentation/providers/my_competitions_providers.dart';
import 'package:app/features/my_competitions/presentation/screen/update_status_screen.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_information_card.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_poster.dart';
import 'package:app/features/my_competitions/presentation/widgets/status_badge.dart';
import 'package:app/features/my_competitions/presentation/widgets/status_disclaimer.dart';
import 'package:app/features/my_competitions/presentation/widgets/status_selection_card.dart';
import 'package:app/features/my_competitions/presentation/widgets/update_status_bottom_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

// ---------------------------------------------------------------------------
// Fake repository
// ---------------------------------------------------------------------------

/// Hand-rolled [MyCompetitionsRepository] double for the Update Status screen.
class FakeMyCompetitionsRepository implements MyCompetitionsRepository {
  FakeMyCompetitionsRepository({
    List<CompetitionParticipation> items = const <CompetitionParticipation>[],
    this.throwOnUpdateStatus = false,
    this.updateStatusGate,
  }) : items = List<CompetitionParticipation>.of(items);

  /// Mutable in-memory store returned by [fetchParticipations].
  final List<CompetitionParticipation> items;

  /// When `true`, every [updateStatus] call throws (after being logged and
  /// gated) and the in-memory list is left untouched.
  bool throwOnUpdateStatus;

  /// Optional gate for [updateStatus]: when set, the call stays pending until
  /// the completer completes, so a test can observe the "saving" state while
  /// the write is still in flight. Tests must always complete the gate.
  Completer<void>? updateStatusGate;

  /// Number of [updateStatus] calls received.
  int updateStatusCallCount = 0;

  /// Id passed to the most recent [updateStatus] call.
  String? lastUpdatedId;

  /// Status passed to the most recent [updateStatus] call.
  ParticipationStatus? lastRequestedStatus;

  @override
  Future<List<CompetitionParticipation>> fetchParticipations() async {
    return List<CompetitionParticipation>.unmodifiable(items);
  }

  @override
  Future<void> updateStatus(
    String participationId,
    ParticipationStatus newStatus,
  ) async {
    updateStatusCallCount++;
    lastUpdatedId = participationId;
    lastRequestedStatus = newStatus;

    final gate = updateStatusGate;
    if (gate != null) {
      await gate.future;
    }
    if (throwOnUpdateStatus) {
      throw StateError('Simulated status update failure');
    }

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

// ---------------------------------------------------------------------------
// Fixtures
// ---------------------------------------------------------------------------

/// Builds a participation with realistic values.
///
/// Defaults describe fixture A (a planned UI/UX participation, no network
/// poster); pass overrides for extra fixtures. Dates are never rendered by the
/// information card, hence the fixed default.
CompetitionParticipation _participation({
  String id = 'participation-1',
  String userId = 'user-1',
  String competitionId = 'competition-1',
  String title = 'Telkom UI/UX Design Challenge',
  ParticipationStatus status = ParticipationStatus.planned,
  String? posterUrl = '',
  DateTime? startDate,
  DateTime? endDate,
  CompetitionMode? mode = CompetitionMode.online,
  String? category = 'UI/UX Design',
  int? year = 2026,
  bool isBookmarked = false,
}) {
  return CompetitionParticipation(
    id: id,
    userId: userId,
    competitionId: competitionId,
    title: title,
    posterUrl: posterUrl,
    status: status,
    startDate: startDate ?? DateTime(2026, 11, 5),
    endDate: endDate,
    mode: mode,
    category: category,
    year: year,
    isBookmarked: isBookmarked,
  );
}

// ---------------------------------------------------------------------------
// Harness
// ---------------------------------------------------------------------------

/// Launcher route of the local router: mirrors the My Competitions screen's
/// `context.push<ParticipationStatus>` call and shows the popped result.
class _Launcher extends StatefulWidget {
  const _Launcher({required this.extra});

  /// Navigation extra handed to the update route (`null` exercises the
  /// screen's defensive state).
  final Object? extra;

  @override
  State<_Launcher> createState() => _LauncherState();
}

class _LauncherState extends State<_Launcher> {
  String _result = 'none';

  Future<void> _open() async {
    final status = await context.push<ParticipationStatus>(
      '/my-competitions/competition-1/update-status',
      extra: widget.extra,
    );
    if (!mounted) {
      return;
    }
    setState(() => _result = status?.label ?? 'none');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('RESULT: $_result'),
            TextButton(onPressed: _open, child: const Text('OPEN')),
          ],
        ),
      ),
    );
  }
}

/// Pumps a [ProviderScope] with [repository] injected and a local [GoRouter]
/// whose `/launcher` route pushes the full-screen update route on the root
/// navigator (exactly like the app's `parentNavigatorKey: rootNavigatorKey`).
Future<void> _pumpUpdateStatusFlow(
  WidgetTester tester, {
  required FakeMyCompetitionsRepository repository,
  required Object? extra,
}) {
  final navigatorKey = GlobalKey<NavigatorState>(debugLabel: 'test-root');
  final router = GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: '/launcher',
    routes: <RouteBase>[
      GoRoute(
        path: '/launcher',
        builder: (BuildContext context, GoRouterState _) =>
            _Launcher(extra: extra),
      ),
      GoRoute(
        path: '/my-competitions/:competitionId/update-status',
        parentNavigatorKey: navigatorKey,
        builder: (BuildContext context, GoRouterState state) {
          final pushed = state.extra;
          return UpdateStatusScreen(
            participation: pushed is CompetitionParticipation ? pushed : null,
          );
        },
      ),
    ],
  );

  return tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        myCompetitionsRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
}

/// Taps the launcher's OPEN button and settles the push transition.
Future<void> _openUpdateStatusScreen(WidgetTester tester) async {
  expect(find.text('OPEN'), findsOneWidget);
  await tester.tap(find.text('OPEN'));
  await tester.pumpAndSettle();
}

/// Taps the [StatusSelectionCard] for [status] (scrolling it into view first).
Future<void> _selectStatusCard(
  WidgetTester tester,
  ParticipationStatus status,
) async {
  final finder = find.widgetWithText(StatusSelectionCard, status.label);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Finder for the Save Changes button inside the bottom action bar.
Finder _saveAction() => find.descendant(
  of: find.byType(UpdateStatusBottomActions),
  matching: find.byType(FilledButton),
);

/// Finder for the Cancel button inside the bottom action bar.
Finder _cancelAction() => find.descendant(
  of: find.byType(UpdateStatusBottomActions),
  matching: find.byType(OutlinedButton),
);

/// The Save Changes button widget (for enabled/disabled assertions).
FilledButton _saveButton(WidgetTester tester) =>
    tester.widget<FilledButton>(_saveAction());

/// The Cancel button widget (for enabled/disabled assertions).
OutlinedButton _cancelButton(WidgetTester tester) =>
    tester.widget<OutlinedButton>(_cancelAction());

/// The [StatusSelectionCard] rendering [status].
StatusSelectionCard _card(WidgetTester tester, ParticipationStatus status) =>
    tester.widget<StatusSelectionCard>(
      find.widgetWithText(StatusSelectionCard, status.label),
    );

/// The single selected [StatusSelectionCard]; asserts uniqueness.
StatusSelectionCard _selectedCard(WidgetTester tester) {
  final selected = tester
      .widgetList<StatusSelectionCard>(find.byType(StatusSelectionCard))
      .where((card) => card.selected)
      .toList();
  expect(
    selected,
    hasLength(1),
    reason: 'exactly one status card must be selected',
  );
  return selected.single;
}

void main() {
  testWidgets('AppBar shows the centered "Update Status" title over the list', (
    WidgetTester tester,
  ) async {
    final participation = _participation();
    await _pumpUpdateStatusFlow(
      tester,
      repository: FakeMyCompetitionsRepository(items: [participation]),
      extra: participation,
    );
    await _openUpdateStatusScreen(tester);

    expect(find.byType(AppBar), findsOneWidget);
    final appBar = tester.widget<AppBar>(find.byType(AppBar));
    expect(appBar.centerTitle, isTrue);
    expect(appBar.backgroundColor, AppColors.surface);
    expect(find.widgetWithText(AppBar, 'Update Status'), findsOneWidget);
    expect(find.text('Choose a status'), findsOneWidget);
  });

  testWidgets(
    'information card mirrors the pushed participation (fixture A then B)',
    (WidgetTester tester) async {
      final fixtureA = _participation();
      await _pumpUpdateStatusFlow(
        tester,
        repository: FakeMyCompetitionsRepository(items: [fixtureA]),
        extra: fixtureA,
      );
      await _openUpdateStatusScreen(tester);

      final cardA = find.byType(CompetitionInformationCard);
      expect(cardA, findsOneWidget);
      expect(
        find.descendant(of: cardA, matching: find.text('UI/UX Design')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: cardA,
          matching: find.text('Telkom UI/UX Design Challenge'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: cardA, matching: find.text('2026')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: cardA, matching: find.text('Current Status')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<StatusBadge>(
              find.descendant(of: cardA, matching: find.byType(StatusBadge)),
            )
            .status,
        ParticipationStatus.planned,
      );

      // Restyle lock: category text is brand red, poster renders 70x70.
      final categoryText = tester.widget<Text>(
        find.descendant(of: cardA, matching: find.text('UI/UX Design')),
      );
      expect(categoryText.style?.color, AppColors.primary);
      expect(
        tester.getSize(
          find.descendant(of: cardA, matching: find.byType(CompetitionPoster)),
        ),
        const Size(70, 70),
      );

      final fixtureB = _participation(
        id: 'participation-2',
        competitionId: 'competition-2',
        title: 'Nusantara Web Sprint',
        status: ParticipationStatus.registered,
        category: 'Web Development',
        year: 2027,
      );
      await _pumpUpdateStatusFlow(
        tester,
        repository: FakeMyCompetitionsRepository(items: [fixtureB]),
        extra: fixtureB,
      );
      await _openUpdateStatusScreen(tester);

      final cardB = find.byType(CompetitionInformationCard);
      expect(cardB, findsOneWidget);
      expect(
        find.descendant(of: cardB, matching: find.text('Web Development')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: cardB, matching: find.text('Nusantara Web Sprint')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: cardB, matching: find.text('2027')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<StatusBadge>(
              find.descendant(of: cardB, matching: find.byType(StatusBadge)),
            )
            .status,
        ParticipationStatus.registered,
      );

      // Fixture A's values must not survive the swap: nothing is hardcoded.
      expect(find.text('UI/UX Design'), findsNothing);
      expect(find.text('Telkom UI/UX Design Challenge'), findsNothing);
      expect(find.text('2026'), findsNothing);
    },
  );

  testWidgets('default state selects the persisted status and disables Save', (
    WidgetTester tester,
  ) async {
    final participation = _participation(status: ParticipationStatus.preparing);
    await _pumpUpdateStatusFlow(
      tester,
      repository: FakeMyCompetitionsRepository(items: [participation]),
      extra: participation,
    );
    await _openUpdateStatusScreen(tester);

    expect(_selectedCard(tester).status, ParticipationStatus.preparing);
    expect(_card(tester, ParticipationStatus.preparing).selected, isTrue);
    expect(_card(tester, ParticipationStatus.planned).selected, isFalse);
    expect(_saveButton(tester).onPressed, isNull);
    expect(_cancelButton(tester).onPressed, isNotNull);
    expect(
      find.descendant(of: _saveAction(), matching: find.text('Save Changes')),
      findsOneWidget,
    );
  });

  testWidgets('tapping a status card or its bare radio moves the selection', (
    WidgetTester tester,
  ) async {
    final participation = _participation();
    await _pumpUpdateStatusFlow(
      tester,
      repository: FakeMyCompetitionsRepository(items: [participation]),
      extra: participation,
    );
    await _openUpdateStatusScreen(tester);

    await _selectStatusCard(tester, ParticipationStatus.completed);
    expect(_selectedCard(tester).status, ParticipationStatus.completed);

    // The trailing radio is a bare `Radio<ParticipationStatus>` wired through
    // the ancestor RadioGroup (no deprecated groupValue/onChanged on it).
    final registeredRadio = find.descendant(
      of: find.widgetWithText(StatusSelectionCard, 'Registered'),
      matching: find.byType(Radio<ParticipationStatus>),
    );
    expect(
      find.ancestor(
        of: registeredRadio,
        matching: find.byType(RadioGroup<ParticipationStatus>),
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(registeredRadio);
    await tester.pumpAndSettle();
    await tester.tap(registeredRadio);
    await tester.pumpAndSettle();

    expect(_selectedCard(tester).status, ParticipationStatus.registered);
  });

  testWidgets('re-selecting the current status keeps Save disabled', (
    WidgetTester tester,
  ) async {
    final participation = _participation();
    await _pumpUpdateStatusFlow(
      tester,
      repository: FakeMyCompetitionsRepository(items: [participation]),
      extra: participation,
    );
    await _openUpdateStatusScreen(tester);

    await _selectStatusCard(tester, ParticipationStatus.planned);
    expect(_selectedCard(tester).status, ParticipationStatus.planned);
    expect(_saveButton(tester).onPressed, isNull);

    await _selectStatusCard(tester, ParticipationStatus.preparing);
    expect(_selectedCard(tester).status, ParticipationStatus.preparing);
    expect(_card(tester, ParticipationStatus.preparing).selected, isTrue);
    expect(_card(tester, ParticipationStatus.planned).selected, isFalse);
    expect(_saveButton(tester).onPressed, isNotNull);

    // Returning to the persisted status disables Save again.
    await _selectStatusCard(tester, ParticipationStatus.planned);
    expect(_selectedCard(tester).status, ParticipationStatus.planned);
    expect(_saveButton(tester).onPressed, isNull);
  });

  testWidgets('renders the exact status, description and disclaimer copy', (
    WidgetTester tester,
  ) async {
    final participation = _participation();
    await _pumpUpdateStatusFlow(
      tester,
      repository: FakeMyCompetitionsRepository(items: [participation]),
      extra: participation,
    );
    await _openUpdateStatusScreen(tester);

    for (final status in ParticipationStatus.values) {
      final card = find.widgetWithText(StatusSelectionCard, status.label);
      expect(card, findsOneWidget, reason: 'missing card ${status.label}');
      expect(
        find.descendant(of: card, matching: find.text(status.label)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.text(StatusSelectionCard.descriptions[status]!),
        ),
        findsOneWidget,
        reason: 'missing description for ${status.label}',
      );
    }

    // Verbatim PRD copy, guarding against a wrong map entry as well.
    expect(find.text("I'm considering this competition."), findsOneWidget);
    expect(find.text("I'm currently working on my entry."), findsOneWidget);
    expect(find.text('I have submitted registration myself.'), findsOneWidget);
    expect(find.text('My participation has finished.'), findsOneWidget);

    final disclaimer = find.byType(StatusDisclaimer);
    expect(disclaimer, findsOneWidget);
    expect(
      find.descendant(
        of: disclaimer,
        matching: find.text(
          '"Registered" is a personal record and does not confirm '
          'registration with the organizer.',
        ),
      ),
      findsOneWidget,
    );

    expect(
      find.descendant(
        of: find.byType(UpdateStatusBottomActions),
        matching: find.text('Cancel'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(UpdateStatusBottomActions),
        matching: find.text('Save Changes'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Information card placeholder covers empty and null posters', (
    WidgetTester tester,
  ) async {
    for (final String? posterUrl in <String?>['', null]) {
      final participation = _participation(posterUrl: posterUrl);
      await _pumpUpdateStatusFlow(
        tester,
        repository: FakeMyCompetitionsRepository(items: [participation]),
        extra: participation,
      );
      await _openUpdateStatusScreen(tester);

      final card = find.byType(CompetitionInformationCard);
      expect(
        find.descendant(of: card, matching: find.byType(CompetitionPoster)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.byIcon(Icons.emoji_events_outlined),
        ),
        findsOneWidget,
        reason: 'missing trophy placeholder for posterUrl "$posterUrl"',
      );
      expect(
        find.descendant(of: card, matching: find.byType(Image)),
        findsNothing,
        reason: 'no network image may be built for posterUrl "$posterUrl"',
      );
    }
  });

  testWidgets(
    'Save disables both actions while saving, blocks back, then pops',
    (WidgetTester tester) async {
      final gate = Completer<void>();
      final participation = _participation();
      final repository = FakeMyCompetitionsRepository(
        items: [participation],
        updateStatusGate: gate,
      );
      await _pumpUpdateStatusFlow(
        tester,
        repository: repository,
        extra: participation,
      );
      await _openUpdateStatusScreen(tester);
      await _selectStatusCard(tester, ParticipationStatus.registered);

      await tester.tap(_saveAction());
      await tester.pump();

      // In-flight state: both actions disabled, Save swapped for a spinner.
      expect(_saveButton(tester).onPressed, isNull);
      expect(_cancelButton(tester).onPressed, isNull);
      expect(
        find.descendant(
          of: _saveAction(),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      expect(find.text('Save Changes'), findsNothing);
      expect(repository.updateStatusCallCount, 1);

      // PopScope(canPop: false) blocks the system back while saving.
      await tester.pageBack();
      await tester.pump();
      expect(find.byType(UpdateStatusScreen), findsOneWidget);
      expect(find.textContaining('RESULT:'), findsNothing);

      gate.complete();
      await tester.pumpAndSettle();

      expect(find.byType(UpdateStatusScreen), findsNothing);
      expect(find.text('RESULT: Registered'), findsOneWidget);
      expect(repository.updateStatusCallCount, 1);
      expect(repository.lastUpdatedId, 'participation-1');
      expect(repository.lastRequestedStatus, ParticipationStatus.registered);
    },
  );

  testWidgets('double-tapping Save while in flight calls the repository once', (
    WidgetTester tester,
  ) async {
    final gate = Completer<void>();
    final participation = _participation();
    final repository = FakeMyCompetitionsRepository(
      items: [participation],
      updateStatusGate: gate,
    );
    await _pumpUpdateStatusFlow(
      tester,
      repository: repository,
      extra: participation,
    );
    await _openUpdateStatusScreen(tester);
    await _selectStatusCard(tester, ParticipationStatus.completed);

    // Two taps in the same frame: the second reaches the re-entry guard of
    // `_saveChanges` because the button is not rebuilt yet.
    await tester.tap(_saveAction());
    await tester.tap(_saveAction());
    await tester.pump();
    expect(
      repository.updateStatusCallCount,
      1,
      reason: 'an in-flight save must not be re-entered',
    );

    // Later taps land on the disabled button and are ignored too.
    await tester.tap(_saveAction(), warnIfMissed: false);
    await tester.pump();
    expect(repository.updateStatusCallCount, 1);

    gate.complete();
    await tester.pumpAndSettle();

    expect(find.text('RESULT: Completed'), findsOneWidget);
    expect(repository.updateStatusCallCount, 1);
    expect(repository.lastRequestedStatus, ParticipationStatus.completed);
  });

  testWidgets('failed save keeps the selection, then a retry succeeds', (
    WidgetTester tester,
  ) async {
    final participation = _participation();
    final repository = FakeMyCompetitionsRepository(
      items: [participation],
      throwOnUpdateStatus: true,
    );
    await _pumpUpdateStatusFlow(
      tester,
      repository: repository,
      extra: participation,
    );
    await _openUpdateStatusScreen(tester);
    await _selectStatusCard(tester, ParticipationStatus.registered);

    await tester.tap(_saveAction());
    await tester.pump();
    await tester.pumpAndSettle();

    expect(
      find.text('Could not update status. Please try again.'),
      findsOneWidget,
    );
    expect(find.byType(UpdateStatusScreen), findsOneWidget);
    expect(_selectedCard(tester).status, ParticipationStatus.registered);
    expect(_saveButton(tester).onPressed, isNotNull);
    expect(repository.updateStatusCallCount, 1);

    repository.throwOnUpdateStatus = false;
    await tester.tap(_saveAction());
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.byType(UpdateStatusScreen), findsNothing);
    expect(find.text('RESULT: Registered'), findsOneWidget);
    expect(repository.updateStatusCallCount, 2);

    // Drain the SnackBar's auto-dismiss timer so none outlives the test.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(
      find.text('Could not update status. Please try again.'),
      findsNothing,
    );
  });

  testWidgets('Cancel leaves without saving and pops a null result', (
    WidgetTester tester,
  ) async {
    final participation = _participation();
    final repository = FakeMyCompetitionsRepository(items: [participation]);
    await _pumpUpdateStatusFlow(
      tester,
      repository: repository,
      extra: participation,
    );
    await _openUpdateStatusScreen(tester);
    await _selectStatusCard(tester, ParticipationStatus.completed);

    await tester.tap(
      find.descendant(
        of: find.byType(UpdateStatusBottomActions),
        matching: find.text('Cancel'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(UpdateStatusScreen), findsNothing);
    expect(find.text('RESULT: none'), findsOneWidget);
    expect(repository.updateStatusCallCount, 0);
    expect(repository.lastUpdatedId, isNull);
    expect(repository.lastRequestedStatus, isNull);
  });

  testWidgets('system back leaves without saving (never auto-saves)', (
    WidgetTester tester,
  ) async {
    final participation = _participation();
    final repository = FakeMyCompetitionsRepository(items: [participation]);
    await _pumpUpdateStatusFlow(
      tester,
      repository: repository,
      extra: participation,
    );
    await _openUpdateStatusScreen(tester);
    await _selectStatusCard(tester, ParticipationStatus.registered);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(UpdateStatusScreen), findsNothing);
    expect(find.text('RESULT: none'), findsOneWidget);
    expect(repository.updateStatusCallCount, 0);
  });

  testWidgets(
    'null extra renders the defensive "Competition not found." state',
    (WidgetTester tester) async {
      await _pumpUpdateStatusFlow(
        tester,
        repository: FakeMyCompetitionsRepository(items: [_participation()]),
        extra: null,
      );
      await _openUpdateStatusScreen(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('Competition not found.'), findsOneWidget);
      expect(find.widgetWithText(AppBar, 'Update Status'), findsOneWidget);
      expect(find.byIcon(Icons.emoji_events_outlined), findsOneWidget);
      expect(find.text('Choose a status'), findsNothing);
      expect(find.byType(StatusSelectionCard), findsNothing);
      expect(find.byType(UpdateStatusBottomActions), findsNothing);
    },
  );

  testWidgets('tapping the disabled Save button never reaches the repository', (
    WidgetTester tester,
  ) async {
    final participation = _participation();
    final repository = FakeMyCompetitionsRepository(items: [participation]);
    await _pumpUpdateStatusFlow(
      tester,
      repository: repository,
      extra: participation,
    );
    await _openUpdateStatusScreen(tester);

    expect(_saveButton(tester).onPressed, isNull);
    await tester.tap(_saveAction(), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(repository.updateStatusCallCount, 0);
    expect(find.byType(UpdateStatusScreen), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('Save Changes is wider than Cancel in the action bar', (
    WidgetTester tester,
  ) async {
    final participation = _participation();
    await _pumpUpdateStatusFlow(
      tester,
      repository: FakeMyCompetitionsRepository(items: [participation]),
      extra: participation,
    );
    await _openUpdateStatusScreen(tester);

    final saveWidth = tester.getSize(_saveAction()).width;
    final cancelWidth = tester.getSize(_cancelAction()).width;
    expect(saveWidth, greaterThan(cancelWidth));
  });

  testWidgets('small 360x640 screen scrolls the list without overflow', (
    WidgetTester tester,
  ) async {
    const longTitle =
        'National Digital Innovation Championship with an Extremely Long '
        'Multi-Stage Competition Name That Wraps Across Several Lines';

    tester.view.physicalSize = const Size(360 * 3, 640 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final participation = _participation(title: longTitle);
    await _pumpUpdateStatusFlow(
      tester,
      repository: FakeMyCompetitionsRepository(items: [participation]),
      extra: participation,
    );
    await _openUpdateStatusScreen(tester);

    // Collected first so the scroll/layout assertions below run (and report)
    // before the final takeException() checks: a layout regression still
    // fails the test.
    final initialException = tester.takeException();

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -250),
    );
    await tester.pumpAndSettle();
    final scrollException = tester.takeException();

    // The bottom actions stay pinned inside the small viewport.
    for (final finder in <Finder>[_saveAction(), _cancelAction()]) {
      final rect = tester.getRect(finder);
      expect(rect.top, greaterThanOrEqualTo(0.0));
      expect(rect.bottom, lessThanOrEqualTo(640.0));
    }

    // Scrolled to the end: the last status card is on screen.
    final completedCard = find.widgetWithText(StatusSelectionCard, 'Completed');
    expect(completedCard, findsOneWidget);
    expect(tester.getRect(completedCard).bottom, lessThanOrEqualTo(640.0));
    expect(find.byType(StatusDisclaimer), findsOneWidget);

    expect(scrollException, isNull, reason: 'scrolling added a layout error');
    expect(
      initialException,
      isNull,
      reason: 'initial layout on a 360x640 screen',
    );
  });
}
