/// Widget tests for the "My Competitions" screen (FR-01..FR-08, PRD v1.0
/// §7/§9/§12).
///
/// Harness notes:
/// * [FakeMyCompetitionsRepository] is a hand-rolled double injected through
///   `myCompetitionsRepositoryProvider` (no mocktail/intl dependency). It owns
///   a mutable in-memory list, applies zero latency by default, can be told to
///   fail fetches (once or always) as well as bookmark/status mutations, and
///   logs every call it receives.
/// * [FakeMyCompetitionsRepository.setBookmarkGate] holds a bookmark write in
///   flight so the optimistic update required by PRD v1.0 §9.8 can be observed
///   on a single frame, before the repository completes.
/// * Navigation tests build a *local* [GoRouter] instead of the app's global
///   `appRouter`, which boots at `/splash` and leaves a pending 3-second timer.
/// * Assertions use the PRD copy verbatim; finders are scoped to a single
///   [CompetitionCard] or [UpdateStatusSheet] whenever a string such as
///   "Planned" or "Update Status" appears in more than one place.
/// * Fixtures follow the PRD v1.0 participation contract (`title`, nullable
///   `startDate`, optional `endDate`, nullable-or-empty `posterUrl`); no
///   fixture uses a non-empty url, so no network image is ever requested.
library;

import 'dart:async';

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
    this.setBookmarkGate,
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

  /// Optional gate for [setBookmark]: when set, the call stays pending until
  /// the completer completes (instead of waiting [mutationLatency]), which lets
  /// a test observe the optimistic bookmark state while the write is still in
  /// flight (PRD v1.0 §9.8). Tests must always complete the gate.
  final Completer<void>? setBookmarkGate;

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
    final gate = setBookmarkGate;
    if (gate != null) {
      await gate.future;
    } else {
      await Future<void>.delayed(mutationLatency);
    }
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
  required String title,
  required ParticipationStatus status,
  DateTime? startDate,
  DateTime? endDate,
  CompetitionMode? mode,
  String? posterUrl,
  bool isBookmarked = false,
}) {
  return CompetitionParticipation(
    id: id,
    userId: 'user-1',
    competitionId: competitionId,
    title: title,
    posterUrl: posterUrl,
    status: status,
    startDate: startDate,
    endDate: endDate,
    mode: mode,
    isBookmarked: isBookmarked,
  );
}

/// Four participations, one per status: active count is 3 and every status tab
/// shows exactly one card. Only the completed one is bookmarked. The seed
/// fixture carries no `endDate`; date-range cases use `_plannedWithDateRange()`.
List<CompetitionParticipation> _seedParticipations() {
  return <CompetitionParticipation>[
    _participation(
      id: 'participation-1',
      competitionId: 'competition-1',
      title: 'Alpha Hackathon',
      status: ParticipationStatus.planned,
      startDate: DateTime(2026, 11, 5),
      mode: CompetitionMode.online,
    ),
    _participation(
      id: 'participation-2',
      competitionId: 'competition-2',
      title: 'Beta Bootcamp',
      status: ParticipationStatus.preparing,
      startDate: DateTime(2026, 12, 1),
      mode: CompetitionMode.offline,
    ),
    _participation(
      id: 'participation-3',
      competitionId: 'competition-3',
      title: 'Gamma Game Jam',
      status: ParticipationStatus.registered,
      startDate: DateTime(2027, 1, 20),
      mode: CompetitionMode.hybrid,
    ),
    _participation(
      id: 'participation-4',
      competitionId: 'competition-4',
      title: 'Delta Datathon',
      status: ParticipationStatus.completed,
      startDate: DateTime(2026, 8, 10),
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
      title: 'Alpha Hackathon',
      status: ParticipationStatus.planned,
      startDate: DateTime(2026, 11, 5),
      mode: CompetitionMode.online,
    ),
  ];
}

/// A single planned participation whose start date is unknown (PRD §9.6).
List<CompetitionParticipation> _plannedWithoutStartDate() {
  return <CompetitionParticipation>[
    _participation(
      id: 'participation-1',
      competitionId: 'competition-1',
      title: 'Alpha Hackathon',
      status: ParticipationStatus.planned,
      mode: CompetitionMode.online,
    ),
  ];
}

/// A single planned participation running 2026-11-10 → 2026-11-12, used to
/// assert the ranged date copy (PRD §9.6).
List<CompetitionParticipation> _plannedWithDateRange() {
  return <CompetitionParticipation>[
    _participation(
      id: 'participation-1',
      competitionId: 'competition-1',
      title: 'Alpha Hackathon',
      status: ParticipationStatus.planned,
      startDate: DateTime(2026, 11, 10),
      endDate: DateTime(2026, 11, 12),
      mode: CompetitionMode.online,
    ),
  ];
}

/// Two planned participations exercising both poster fallbacks: a `null`
/// poster url and an empty string (PRD §9.3/§14.5).
List<CompetitionParticipation> _posterFallbacks() {
  return <CompetitionParticipation>[
    _participation(
      id: 'participation-1',
      competitionId: 'competition-1',
      title: 'Alpha Hackathon',
      status: ParticipationStatus.planned,
      startDate: DateTime(2026, 11, 5),
      mode: CompetitionMode.online,
    ),
    _participation(
      id: 'participation-2',
      competitionId: 'competition-2',
      title: 'Beta Bootcamp',
      status: ParticipationStatus.planned,
      startDate: DateTime(2026, 11, 6),
      mode: CompetitionMode.offline,
      posterUrl: '',
    ),
  ];
}

/// Six planned participations, long enough to scroll on a phone-sized screen.
List<CompetitionParticipation> _manyPlanned() {
  return <CompetitionParticipation>[
    for (var index = 1; index <= 6; index++)
      _participation(
        id: 'participation-$index',
        competitionId: 'competition-$index',
        title: 'Scroll Competition $index',
        status: ParticipationStatus.planned,
        startDate: DateTime(2026, 11, index),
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

/// Finds the [CompetitionCard] whose title is [title].
Finder _cardFor(String title) {
  return find.ancestor(
    of: find.text(title),
    matching: find.byType(CompetitionCard),
  );
}

/// Finds the [ChoiceChip] carrying [label], e.g. `Completed (1)`.
Finder _chipFor(String label) => find.widgetWithText(ChoiceChip, label);

/// Finds the bookmark [IconButton] inside [card].
Finder _bookmarkButtonIn(Finder card) =>
    find.descendant(of: card, matching: find.byTooltip('Bookmark'));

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
    'card renders title, badge, date, mode, button and bookmark icon',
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
      // No `endDate` fixture → the single start date is rendered (PRD §9.6).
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
    'card shows "Date TBD" when the start date is unknown (PRD §9.6)',
    (WidgetTester tester) async {
      await _pumpScreen(
        tester,
        repository: FakeMyCompetitionsRepository(
          items: _plannedWithoutStartDate(),
        ),
      );
      await tester.pumpAndSettle();

      final card = _cardFor('Alpha Hackathon');
      expect(card, findsOneWidget);

      // The date row always renders; a null `startDate` falls back to the copy.
      expect(
        find.descendant(
          of: card,
          matching: find.byIcon(Icons.calendar_today_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('Date TBD')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'card shows an en dash date range for multi-day competitions (PRD §9.6)',
    (WidgetTester tester) async {
      await _pumpScreen(
        tester,
        repository: FakeMyCompetitionsRepository(
          items: _plannedWithDateRange(),
        ),
      );
      await tester.pumpAndSettle();

      final card = _cardFor('Alpha Hackathon');
      expect(card, findsOneWidget);

      // Exact copy from PRD §9.6: en dash (U+2013), not a hyphen.
      expect(
        find.descendant(of: card, matching: find.text('10 \u2013 12 Nov 2026')),
        findsOneWidget,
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
      final bookmarkButton = _bookmarkButtonIn(plannedCard);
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

  testWidgets(
    'bookmark flips optimistically before the repository completes (PRD §9.8)',
    (WidgetTester tester) async {
      // The gate keeps the repository write in flight so the single-frame
      // assertion below can only pass through the optimistic local update.
      final gate = Completer<void>();
      final repository = FakeMyCompetitionsRepository(
        items: _plannedOnly(),
        setBookmarkGate: gate,
      );
      await _pumpScreen(tester, repository: repository);
      await tester.pumpAndSettle();

      final card = _cardFor('Alpha Hackathon');
      final bookmarkButton = _bookmarkButtonIn(card);
      expect(
        find.descendant(
          of: bookmarkButton,
          matching: find.byIcon(Icons.bookmark_border_rounded),
        ),
        findsOneWidget,
      );

      await tester.tap(bookmarkButton);
      // Exactly one frame; the repository write is still gated, so the flip
      // can only come from the optimistic update.
      await tester.pump();

      expect(repository.calls, contains('setBookmark:participation-1:true'));
      expect(
        find.descendant(
          of: bookmarkButton,
          matching: find.byIcon(Icons.bookmark_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: bookmarkButton,
          matching: find.byIcon(Icons.bookmark_border_rounded),
        ),
        findsNothing,
      );
      expect(find.byType(SnackBar), findsNothing);

      // Release the gate before the test ends: the write succeeds and the
      // optimistic flip is kept.
      gate.complete();
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: bookmarkButton,
          matching: find.byIcon(Icons.bookmark_rounded),
        ),
        findsOneWidget,
      );
      expect(find.byType(SnackBar), findsNothing);
      expect(
        repository.calls.where((call) => call.startsWith('setBookmark')).length,
        1,
      );
    },
  );

  testWidgets(
    'failed bookmark reverts the optimistic flip and shows a snackbar (PRD §9.8)',
    (WidgetTester tester) async {
      final repository = FakeMyCompetitionsRepository(
        items: _plannedOnly(),
        throwOnSetBookmark: true,
      );
      await _pumpScreen(tester, repository: repository);
      await tester.pumpAndSettle();

      final card = _cardFor('Alpha Hackathon');
      final bookmarkButton = _bookmarkButtonIn(card);
      expect(
        find.descendant(
          of: bookmarkButton,
          matching: find.byIcon(Icons.bookmark_border_rounded),
        ),
        findsOneWidget,
      );

      await tester.tap(bookmarkButton);
      // Single frame: the optimistic flip is already visible, while the
      // zero-latency repository write has not failed yet (no frame elapsed).
      await tester.pump();

      expect(repository.calls, contains('setBookmark:participation-1:true'));
      expect(
        find.descendant(
          of: bookmarkButton,
          matching: find.byIcon(Icons.bookmark_rounded),
        ),
        findsOneWidget,
      );
      expect(find.byType(SnackBar), findsNothing);

      // Once the write fails, the flip is reverted and the snackbar appears.
      await tester.pumpAndSettle();

      expect(
        find.text('Could not update bookmark. Please try again.'),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: bookmarkButton,
          matching: find.byIcon(Icons.bookmark_border_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: bookmarkButton,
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
    expect(
      find.text('No competitions found in this category.'),
      findsOneWidget,
    );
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
    expect(
      find.text('No competitions found in this category.'),
      findsOneWidget,
    );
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
            title: 'Modality Mystery',
            status: ParticipationStatus.planned,
            startDate: DateTime(2026, 11, 5),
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

  testWidgets('card placeholder covers null and empty poster urls (PRD §9.3)', (
    WidgetTester tester,
  ) async {
    await _pumpScreen(
      tester,
      repository: FakeMyCompetitionsRepository(items: _posterFallbacks()),
    );
    await tester.pumpAndSettle();

    // `null` (Alpha) and `''` (Beta) must both fall back to the placeholder;
    // neither may attempt a network image load.
    for (final title in <String>['Alpha Hackathon', 'Beta Bootcamp']) {
      final card = _cardFor(title);
      expect(card, findsOneWidget, reason: 'missing card for $title');
      expect(
        find.descendant(
          of: card,
          matching: find.byIcon(Icons.emoji_events_outlined),
        ),
        findsOneWidget,
        reason: 'missing trophy placeholder for $title',
      );
      expect(
        find.descendant(of: card, matching: find.byType(Image)),
        findsNothing,
        reason: 'no image widget may be built for $title',
      );
    }

    // Guard against finder ambiguity: once the list is empty, the empty state
    // renders the same trophy icon, so the card-scoped finders above are the
    // only reliable ones while a card is on screen.
    await tester.tap(_chipFor('Completed (0)'));
    await tester.pumpAndSettle();

    expect(find.byType(CompetitionCard), findsNothing);
    expect(find.byIcon(Icons.emoji_events_outlined), findsOneWidget);
  });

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
      expect(
        find.text('No competitions found in this category.'),
        findsOneWidget,
      );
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
            title: longName,
            status: ParticipationStatus.planned,
            startDate: DateTime(2027, 3, 14),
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

  testWidgets('TC-12: small and large phone sizes scroll without overflow', (
    WidgetTester tester,
  ) async {
    const sizes = <(String, Size, double)>[
      ('small phone 360x640', Size(360, 640), 3),
      ('large phone 412x915', Size(412, 915), 3),
    ];

    for (final (label, logicalSize, ratio) in sizes) {
      tester.view.physicalSize = logicalSize * ratio;
      tester.view.devicePixelRatio = ratio;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await _pumpScreen(
        tester,
        repository: FakeMyCompetitionsRepository(items: _manyPlanned()),
      );
      await tester.pumpAndSettle();

      expect(
        tester.takeException(),
        isNull,
        reason: '$label: the initial layout must not overflow',
      );
      expect(find.text('6 active competitions'), findsOneWidget);

      // Scroll to the end of the list in steps; the clamping physics of the
      // default platform stop oversized drags at the list boundary.
      for (var step = 0; step < 6; step++) {
        await tester.drag(find.byType(ListView), const Offset(0, -400));
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: '$label: scrolling step $step must not overflow',
        );
      }

      // The bottom structure is intact: the list still renders and the last
      // card is reachable and fully laid out.
      expect(find.byType(ListView), findsOneWidget);
      expect(find.byType(CompetitionCard), findsWidgets);
      expect(
        find.descendant(
          of: _cardFor('Scroll Competition 6'),
          matching: find.text('Update Status'),
        ),
        findsOneWidget,
        reason: '$label: the last card must be fully rendered after scrolling',
      );
    }
  });
}
