/// Widget tests for the "My Competitions" screen (FR-01..FR-08, PRD §7/§12).
///
/// Harness notes:
/// * [FakeMyCompetitionsRepository] is a hand-rolled double injected through
///   `myCompetitionsRepositoryProvider` (no mocktail/intl dependency). It owns
///   a mutable in-memory list, applies zero latency by default, can be told to
///   fail fetches (once or always) as well as bookmark/status mutations, and
///   logs every call it receives.
/// * Navigation tests build a *local* [GoRouter] instead of the app's global
///   `appRouter`, which boots at `/splash` and leaves a pending 3-second timer.
/// * Assertions use the PRD copy verbatim; finders are scoped to a single
///   [CompetitionCard] or [UpdateStatusSheet] whenever a string such as
///   "Planned" or "Update Status" appears in more than one place.
library;

import 'package:app/features/my_competitions/data/my_competitions_repository.dart';
import 'package:app/features/my_competitions/domain/competition_participation.dart';
import 'package:app/features/my_competitions/presentation/providers/my_competitions_providers.dart';
import 'package:app/features/my_competitions/presentation/screen/competition_detail_screen.dart';
import 'package:app/features/my_competitions/presentation/screen/my_competitions_screen.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_card.dart';
import 'package:app/features/my_competitions/presentation/widgets/update_status_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

// ---------------------------------------------------------------------------
// Fake repository
// ---------------------------------------------------------------------------

/// Hand-rolled [MyCompetitionsRepository] double for widget tests.
class FakeMyCompetitionsRepository implements MyCompetitionsRepository {
  FakeMyCompetitionsRepository({
    List<CompetitionParticipation> items = const <CompetitionParticipation>[],
    this.fetchLatency = Duration.zero,
    this.mutationLatency = Duration.zero,
    this.failFetchAttempts = 0,
    this.throwOnSetBookmark = false,
    this.throwOnUpdateStatus = false,
  }) : _items = List<CompetitionParticipation>.of(items);

  /// Delay applied to every [fetchParticipations] call.
  final Duration fetchLatency;

  /// Delay applied to [updateStatus] and [setBookmark] calls.
  final Duration mutationLatency;

  /// Remaining [fetchParticipations] calls that throw.
  ///
  /// `0` never fails, a positive value fails that many times, and a negative
  /// value fails on every call.
  int failFetchAttempts;

  /// When `true`, every [setBookmark] call throws (after being logged and
  /// delayed) and the in-memory list is left untouched.
  final bool throwOnSetBookmark;

  /// When `true`, every [updateStatus] call throws (after being logged and
  /// delayed) and the in-memory list is left untouched.
  final bool throwOnUpdateStatus;

  final List<CompetitionParticipation> _items;

  /// Ordered log of repository calls, e.g. `setBookmark:participation-1:true`.
  final List<String> calls = <String>[];

  @override
  Future<List<CompetitionParticipation>> fetchParticipations() async {
    calls.add('fetchParticipations');
    await Future<void>.delayed(fetchLatency);
    if (failFetchAttempts != 0) {
      if (failFetchAttempts > 0) {
        failFetchAttempts--;
      }
      throw StateError('Simulated fetch failure');
    }
    return List<CompetitionParticipation>.unmodifiable(
      List<CompetitionParticipation>.of(_items),
    );
  }

  @override
  Future<void> updateStatus(
    String participationId,
    ParticipationStatus newStatus,
  ) async {
    calls.add('updateStatus:$participationId:${newStatus.name}');
    await Future<void>.delayed(mutationLatency);
    if (throwOnUpdateStatus) {
      throw StateError('Simulated status update failure');
    }
    _replace(
      participationId,
      (participation) => participation.copyWith(status: newStatus),
    );
  }

  @override
  Future<void> setBookmark(String participationId, bool bookmarked) async {
    calls.add('setBookmark:$participationId:$bookmarked');
    await Future<void>.delayed(mutationLatency);
    if (throwOnSetBookmark) {
      throw StateError('Simulated bookmark failure');
    }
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
// Fixtures and harness
// ---------------------------------------------------------------------------

CompetitionParticipation _participation({
  required String id,
  required String competitionId,
  required String name,
  required ParticipationStatus status,
  required DateTime date,
  CompetitionMode? mode,
  String? posterUrl,
  bool isBookmarked = false,
}) {
  return CompetitionParticipation(
    id: id,
    userId: 'user-1',
    competitionId: competitionId,
    competitionName: name,
    posterUrl: posterUrl,
    status: status,
    date: date,
    mode: mode,
    isBookmarked: isBookmarked,
  );
}

/// Four participations, one per status: active count is 3 and every status tab
/// shows exactly one card. Only the completed one is bookmarked.
List<CompetitionParticipation> _seedParticipations() {
  return <CompetitionParticipation>[
    _participation(
      id: 'participation-1',
      competitionId: 'competition-1',
      name: 'Alpha Hackathon',
      status: ParticipationStatus.planned,
      date: DateTime(2026, 11, 5),
      mode: CompetitionMode.online,
    ),
    _participation(
      id: 'participation-2',
      competitionId: 'competition-2',
      name: 'Beta Bootcamp',
      status: ParticipationStatus.preparing,
      date: DateTime(2026, 12, 1),
      mode: CompetitionMode.offline,
    ),
    _participation(
      id: 'participation-3',
      competitionId: 'competition-3',
      name: 'Gamma Game Jam',
      status: ParticipationStatus.registered,
      date: DateTime(2027, 1, 20),
      mode: CompetitionMode.hybrid,
    ),
    _participation(
      id: 'participation-4',
      competitionId: 'competition-4',
      name: 'Delta Datathon',
      status: ParticipationStatus.completed,
      date: DateTime(2026, 8, 10),
      isBookmarked: true,
    ),
  ];
}

/// A single planned participation; every other status tab is empty.
List<CompetitionParticipation> _plannedOnly() {
  return <CompetitionParticipation>[
    _participation(
      id: 'participation-1',
      competitionId: 'competition-1',
      name: 'Alpha Hackathon',
      status: ParticipationStatus.planned,
      date: DateTime(2026, 11, 5),
      mode: CompetitionMode.online,
    ),
  ];
}

/// Local router mirroring the app's "My Competitions" branch.
///
/// The global `appRouter` is deliberately avoided: it starts at `/splash` and
/// schedules a 3-second timer that would keep `pumpAndSettle` busy.
GoRouter _testRouter() {
  return GoRouter(
    initialLocation: '/',
    routes: <RouteBase>[
      GoRoute(
        path: '/',
        builder: (BuildContext context, GoRouterState state) =>
            const MyCompetitionsScreen(),
      ),
      GoRoute(
        path: '/my-competitions/:competitionId',
        builder: (BuildContext context, GoRouterState state) =>
            CompetitionDetailScreen(
              competitionId: state.pathParameters['competitionId']!,
            ),
      ),
    ],
  );
}

/// Pumps the screen under test inside a fresh [ProviderScope] with the
/// injected [repository] (no router needed: the screen itself never navigates
/// unless a card is tapped).
Future<void> _pumpScreen(
  WidgetTester tester, {
  required MyCompetitionsRepository repository,
}) {
  return tester.pumpWidget(
    ProviderScope(
      overrides: [
        myCompetitionsRepositoryProvider.overrideWithValue(repository),
      ],
      child: const MaterialApp(home: MyCompetitionsScreen()),
    ),
  );
}

/// Pumps the screen under test inside a [MaterialApp.router] driven by a local
/// router, so card taps can push the detail route.
Future<void> _pumpScreenWithRouter(
  WidgetTester tester, {
  required MyCompetitionsRepository repository,
  required GoRouter router,
}) {
  return tester.pumpWidget(
    ProviderScope(
      overrides: [
        myCompetitionsRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
}

/// Finds the [CompetitionCard] whose name is [name].
Finder _cardFor(String name) {
  return find.ancestor(
    of: find.text(name),
    matching: find.byType(CompetitionCard),
  );
}

/// Finds the [ChoiceChip] carrying [label], e.g. `Completed (1)`.
Finder _chipFor(String label) => find.widgetWithText(ChoiceChip, label);

void main() {
  testWidgets('AppBar shows "My Competitions"', (WidgetTester tester) async {
    await _pumpScreen(
      tester,
      repository: FakeMyCompetitionsRepository(items: _seedParticipations()),
    );
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'My Competitions'), findsOneWidget);
  });

  testWidgets('shows a loading indicator while fetching, then the data state', (
    WidgetTester tester,
  ) async {
    await _pumpScreen(
      tester,
      repository: FakeMyCompetitionsRepository(
        items: _seedParticipations(),
        fetchLatency: const Duration(milliseconds: 300),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('3 active competitions'), findsNothing);

    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('3 active competitions'), findsOneWidget);
    expect(
      find.text('Keep your competition journey on track.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'data state shows the active summary, four counted chips and the Planned tab',
    (WidgetTester tester) async {
      await _pumpScreen(
        tester,
        repository: FakeMyCompetitionsRepository(items: _seedParticipations()),
      );
      await tester.pumpAndSettle();

      expect(find.text('3 active competitions'), findsOneWidget);
      expect(
        find.text('Keep your competition journey on track.'),
        findsOneWidget,
      );

      expect(find.byType(ChoiceChip), findsNWidgets(4));
      for (final label in <String>[
        'Planned (1)',
        'Preparing (1)',
        'Registered (1)',
        'Completed (1)',
      ]) {
        expect(_chipFor(label), findsOneWidget, reason: 'missing chip $label');
      }

      expect(
        tester.widget<ChoiceChip>(_chipFor('Planned (1)')).selected,
        isTrue,
      );
      expect(
        tester.widget<ChoiceChip>(_chipFor('Preparing (1)')).selected,
        isFalse,
      );

      expect(find.text('Alpha Hackathon'), findsOneWidget);
      expect(find.text('Beta Bootcamp'), findsNothing);
      expect(find.byType(CompetitionCard), findsOneWidget);
    },
  );

  testWidgets('tapping the Completed chip filters the list in place (FR-04)', (
    WidgetTester tester,
  ) async {
    await _pumpScreen(
      tester,
      repository: FakeMyCompetitionsRepository(items: _seedParticipations()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Alpha Hackathon'), findsOneWidget);

    await tester.tap(_chipFor('Completed (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Delta Datathon'), findsOneWidget);
    expect(find.text('Alpha Hackathon'), findsNothing);
    expect(find.byType(CompetitionCard), findsOneWidget);
    expect(
      tester.widget<ChoiceChip>(_chipFor('Completed (1)')).selected,
      isTrue,
    );
    expect(
      tester.widget<ChoiceChip>(_chipFor('Planned (1)')).selected,
      isFalse,
    );
  });

  testWidgets(
    'card renders name, badge, date, mode, button and bookmark icon',
    (WidgetTester tester) async {
      await _pumpScreen(
        tester,
        repository: FakeMyCompetitionsRepository(items: _seedParticipations()),
      );
      await tester.pumpAndSettle();

      final plannedCard = _cardFor('Alpha Hackathon');
      expect(plannedCard, findsOneWidget);

      expect(
        find.descendant(of: plannedCard, matching: find.text('Planned')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: plannedCard, matching: find.text('5 Nov 2026')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: plannedCard, matching: find.text('Online')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: plannedCard, matching: find.text('Update Status')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: plannedCard,
          matching: find.byIcon(Icons.bookmark_border_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: plannedCard,
          matching: find.byIcon(Icons.bookmark_rounded),
        ),
        findsNothing,
      );

      // The bookmarked (completed) card shows the filled icon instead.
      await tester.tap(_chipFor('Completed (1)'));
      await tester.pumpAndSettle();

      final completedCard = _cardFor('Delta Datathon');
      expect(completedCard, findsOneWidget);
      expect(
        find.descendant(
          of: completedCard,
          matching: find.byIcon(Icons.bookmark_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: completedCard,
          matching: find.byIcon(Icons.bookmark_border_rounded),
        ),
        findsNothing,
      );
    },
  );

  testWidgets(
    'bookmark toggle calls the repository and flips the icon (FR-08)',
    (WidgetTester tester) async {
      final repository = FakeMyCompetitionsRepository(
        items: _seedParticipations(),
      );
      await _pumpScreen(tester, repository: repository);
      await tester.pumpAndSettle();

      final plannedCard = _cardFor('Alpha Hackathon');
      final bookmarkButton = find.descendant(
        of: plannedCard,
        matching: find.byTooltip('Bookmark'),
      );
      expect(bookmarkButton, findsOneWidget);
      expect(
        find.descendant(
          of: plannedCard,
          matching: find.byIcon(Icons.bookmark_border_rounded),
        ),
        findsOneWidget,
      );

      await tester.tap(bookmarkButton);
      await tester.pumpAndSettle();

      final icon = tester.widget<Icon>(
        find.descendant(of: bookmarkButton, matching: find.byType(Icon)),
      );
      expect(icon.icon, Icons.bookmark_rounded);
      expect(
        find.descendant(
          of: plannedCard,
          matching: find.byIcon(Icons.bookmark_rounded),
        ),
        findsOneWidget,
      );
      expect(repository.calls, contains('setBookmark:participation-1:true'));
    },
  );

  testWidgets('Update Status sheet updates the status and empties the tab', (
    WidgetTester tester,
  ) async {
    final repository = FakeMyCompetitionsRepository(
      items: _seedParticipations(),
    );
    await _pumpScreen(tester, repository: repository);
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: _cardFor('Alpha Hackathon'),
        matching: find.text('Update Status'),
      ),
    );
    await tester.pumpAndSettle();

    final sheet = find.byType(UpdateStatusSheet);
    expect(sheet, findsOneWidget);
    expect(
      find.descendant(of: sheet, matching: find.text('Update Status')),
      findsOneWidget,
    );
    for (final label in <String>[
      'Planned',
      'Preparing',
      'Registered',
      'Completed',
    ]) {
      expect(
        find.descendant(of: sheet, matching: find.text(label)),
        findsOneWidget,
        reason: 'missing sheet option $label',
      );
    }

    // Only the current status row carries the check icon.
    expect(
      find.descendant(of: sheet, matching: find.byIcon(Icons.check_rounded)),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.descendant(of: sheet, matching: find.text('Planned')),
          matching: find.byType(ListTile),
        ),
        matching: find.byIcon(Icons.check_rounded),
      ),
      findsOneWidget,
    );

    await tester.tap(
      find.descendant(of: sheet, matching: find.text('Completed')),
    );
    await tester.pumpAndSettle();

    expect(find.byType(UpdateStatusSheet), findsNothing);
    expect(find.text('Status updated to Completed.'), findsOneWidget);
    expect(
      repository.calls,
      contains('updateStatus:participation-1:completed'),
    );
    expect(find.text('No competitions yet.'), findsOneWidget);
    expect(
      find.text('Explore competitions to start your journey.'),
      findsOneWidget,
    );

    // Let the SnackBar auto-dismiss so no timer outlives the test.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text('Status updated to Completed.'), findsNothing);
  });

  testWidgets('empty state for a status without competitions (PRD §12.2)', (
    WidgetTester tester,
  ) async {
    await _pumpScreen(
      tester,
      repository: FakeMyCompetitionsRepository(items: _plannedOnly()),
    );
    await tester.pumpAndSettle();

    expect(_chipFor('Planned (1)'), findsOneWidget);
    expect(_chipFor('Completed (0)'), findsOneWidget);

    await tester.tap(_chipFor('Completed (0)'));
    await tester.pumpAndSettle();

    expect(find.byType(CompetitionCard), findsNothing);
    expect(find.text('No competitions yet.'), findsOneWidget);
    expect(
      find.text('Explore competitions to start your journey.'),
      findsOneWidget,
    );
  });

  testWidgets('fetch failure shows the error state and Try Again recovers', (
    WidgetTester tester,
  ) async {
    final repository = FakeMyCompetitionsRepository(
      items: _seedParticipations(),
      failFetchAttempts: 1,
    );
    await _pumpScreen(tester, repository: repository);
    await tester.pumpAndSettle();

    expect(find.text('Unable to load competitions.'), findsOneWidget);
    expect(find.text('Please try again.'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Try Again'), findsOneWidget);
    expect(find.byType(CompetitionCard), findsNothing);

    await tester.tap(find.text('Try Again'));
    await tester.pumpAndSettle();

    expect(find.text('Unable to load competitions.'), findsNothing);
    expect(find.text('3 active competitions'), findsOneWidget);
    expect(find.text('Alpha Hackathon'), findsOneWidget);
    expect(
      repository.calls.where((call) => call == 'fetchParticipations').length,
      2,
    );
  });

  testWidgets('tapping a card pushes the competition detail route (FR-06)', (
    WidgetTester tester,
  ) async {
    await _pumpScreenWithRouter(
      tester,
      repository: FakeMyCompetitionsRepository(items: _seedParticipations()),
      router: _testRouter(),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Alpha Hackathon'));
    await tester.pumpAndSettle();

    expect(find.byType(CompetitionDetailScreen), findsOneWidget);
    expect(find.widgetWithText(AppBar, 'Competition Detail'), findsOneWidget);
    expect(find.text('Competition ID: competition-1'), findsOneWidget);
  });

  testWidgets('card without a mode renders no mode icon row (mode null)', (
    WidgetTester tester,
  ) async {
    await _pumpScreen(
      tester,
      repository: FakeMyCompetitionsRepository(
        items: <CompetitionParticipation>[
          _participation(
            id: 'participation-1',
            competitionId: 'competition-1',
            name: 'Modality Mystery',
            status: ParticipationStatus.planned,
            date: DateTime(2026, 11, 5),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    final card = _cardFor('Modality Mystery');
    expect(card, findsOneWidget);

    // The date row always renders; the optional mode row must not.
    expect(
      find.descendant(
        of: card,
        matching: find.byIcon(Icons.calendar_today_rounded),
      ),
      findsOneWidget,
    );
    for (final icon in <IconData>[
      Icons.wifi_rounded,
      Icons.location_on_rounded,
      Icons.sync_alt_rounded,
    ]) {
      expect(
        find.descendant(of: card, matching: find.byIcon(icon)),
        findsNothing,
        reason: 'mode icon $icon must be absent when mode is null',
      );
    }
    for (final label in <String>['Online', 'Offline', 'Hybrid']) {
      expect(
        find.descendant(of: card, matching: find.text(label)),
        findsNothing,
        reason: 'mode label "$label" must be absent when mode is null',
      );
    }
  });

  testWidgets(
    'card without a poster url shows the trophy placeholder inside it',
    (WidgetTester tester) async {
      await _pumpScreen(
        tester,
        repository: FakeMyCompetitionsRepository(items: _plannedOnly()),
      );
      await tester.pumpAndSettle();

      final card = _cardFor('Alpha Hackathon');
      expect(card, findsOneWidget);
      expect(
        find.descendant(
          of: card,
          matching: find.byIcon(Icons.emoji_events_outlined),
        ),
        findsOneWidget,
      );

      // Guard against finder ambiguity: once the list is empty, the empty state
      // renders the same trophy icon, so the card-scoped finder above is the
      // only reliable one while a card is on screen.
      await tester.tap(_chipFor('Completed (0)'));
      await tester.pumpAndSettle();

      expect(find.byType(CompetitionCard), findsNothing);
      expect(find.byIcon(Icons.emoji_events_outlined), findsOneWidget);
    },
  );

  testWidgets('selecting the current status in the sheet is a no-op', (
    WidgetTester tester,
  ) async {
    final repository = FakeMyCompetitionsRepository(items: _plannedOnly());
    await _pumpScreen(tester, repository: repository);
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: _cardFor('Alpha Hackathon'),
        matching: find.text('Update Status'),
      ),
    );
    await tester.pumpAndSettle();

    final sheet = find.byType(UpdateStatusSheet);
    expect(sheet, findsOneWidget);

    // Tap the ListTile carrying the CURRENT status ('Planned'); scoped to the
    // sheet so the card badge and the 'Planned (1)' chip cannot match.
    await tester.tap(
      find.descendant(
        of: sheet,
        matching: find.widgetWithText(ListTile, 'Planned'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(UpdateStatusSheet), findsNothing);
    expect(
      repository.calls.where((call) => call.startsWith('updateStatus')),
      isEmpty,
      reason: 'picking the current status must not hit the repository',
    );
    expect(find.textContaining('Status updated to'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('Alpha Hackathon'), findsOneWidget);
  });

  testWidgets('dismissing the update sheet via the barrier changes nothing', (
    WidgetTester tester,
  ) async {
    final repository = FakeMyCompetitionsRepository(items: _plannedOnly());
    await _pumpScreen(tester, repository: repository);
    await tester.pumpAndSettle();

    final callsBefore = List<String>.of(repository.calls);

    await tester.tap(
      find.descendant(
        of: _cardFor('Alpha Hackathon'),
        matching: find.text('Update Status'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(UpdateStatusSheet), findsOneWidget);

    // Tap the modal barrier above the sheet.
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    expect(find.byType(UpdateStatusSheet), findsNothing);
    expect(repository.calls, callsBefore);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('Alpha Hackathon'), findsOneWidget);
  });

  testWidgets(
    'bookmark failure shows a snackbar and keeps the icon unchanged',
    (WidgetTester tester) async {
      final repository = FakeMyCompetitionsRepository(
        items: _plannedOnly(),
        throwOnSetBookmark: true,
      );
      await _pumpScreen(tester, repository: repository);
      await tester.pumpAndSettle();

      final card = _cardFor('Alpha Hackathon');
      final bookmarkButton = find.descendant(
        of: card,
        matching: find.byTooltip('Bookmark'),
      );
      expect(bookmarkButton, findsOneWidget);
      expect(
        find.descendant(
          of: card,
          matching: find.byIcon(Icons.bookmark_border_rounded),
        ),
        findsOneWidget,
      );

      await tester.tap(bookmarkButton);
      await tester.pumpAndSettle();

      expect(repository.calls, contains('setBookmark:participation-1:true'));
      expect(
        find.text('Could not update bookmark. Please try again.'),
        findsOneWidget,
      );

      // State unchanged: the icon must not flip on failure.
      expect(
        find.descendant(
          of: card,
          matching: find.byIcon(Icons.bookmark_border_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.byIcon(Icons.bookmark_rounded),
        ),
        findsNothing,
      );

      // Let the SnackBar auto-dismiss so no timer outlives the test.
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(
        find.text('Could not update bookmark. Please try again.'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'status failure shows a snackbar and keeps the item in the Planned tab',
    (WidgetTester tester) async {
      final repository = FakeMyCompetitionsRepository(
        items: _plannedOnly(),
        throwOnUpdateStatus: true,
      );
      await _pumpScreen(tester, repository: repository);
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: _cardFor('Alpha Hackathon'),
          matching: find.text('Update Status'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(UpdateStatusSheet),
          matching: find.text('Completed'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(UpdateStatusSheet), findsNothing);
      expect(
        repository.calls,
        contains('updateStatus:participation-1:completed'),
      );
      expect(
        find.text('Could not update status. Please try again.'),
        findsOneWidget,
      );
      expect(find.text('Status updated to Completed.'), findsNothing);

      // State unchanged: the item stays in the Planned tab, counts unchanged.
      expect(find.text('Alpha Hackathon'), findsOneWidget);
      expect(_chipFor('Planned (1)'), findsOneWidget);
      expect(_chipFor('Completed (0)'), findsOneWidget);
      expect(find.text('1 active competition'), findsOneWidget);

      // Let the SnackBar auto-dismiss so no timer outlives the test.
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(
        find.text('Could not update status. Please try again.'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'successful status update refreshes the summary and chip counts',
    (WidgetTester tester) async {
      final repository = FakeMyCompetitionsRepository(
        items: _seedParticipations(),
      );
      await _pumpScreen(tester, repository: repository);
      await tester.pumpAndSettle();

      expect(find.text('3 active competitions'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: _cardFor('Alpha Hackathon'),
          matching: find.text('Update Status'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(UpdateStatusSheet),
          matching: find.text('Completed'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Status updated to Completed.'), findsOneWidget);
      expect(find.text('2 active competitions'), findsOneWidget);
      expect(_chipFor('Planned (0)'), findsOneWidget);
      expect(_chipFor('Completed (2)'), findsOneWidget);

      // The still-selected Planned tab is now empty.
      expect(find.byType(CompetitionCard), findsNothing);
      expect(find.text('No competitions yet.'), findsOneWidget);
      expect(
        find.text('Explore competitions to start your journey.'),
        findsOneWidget,
      );

      // Let the SnackBar auto-dismiss so no timer outlives the test.
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    },
  );

  testWidgets('a very long competition name does not overflow the card', (
    WidgetTester tester,
  ) async {
    const longName =
        'National Digital Innovation Championship with an Extremely Long '
        'Multi-Stage Competition Name That Wraps Across Several Lines 2026';

    await _pumpScreen(
      tester,
      repository: FakeMyCompetitionsRepository(
        items: <CompetitionParticipation>[
          ..._seedParticipations(),
          _participation(
            id: 'participation-5',
            competitionId: 'competition-5',
            name: longName,
            status: ParticipationStatus.planned,
            date: DateTime(2027, 3, 14),
            mode: CompetitionMode.hybrid,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(CompetitionCard), findsNWidgets(2));
    expect(
      find.descendant(of: _cardFor(longName), matching: find.text(longName)),
      findsOneWidget,
    );
  });
}
