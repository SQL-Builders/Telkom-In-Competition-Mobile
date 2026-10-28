/// Widget tests for the full-screen Competition Detail screen (Competition
/// Detail spec §4–§15).
///
/// Harness notes:
/// * [FakeMyCompetitionsRepository] is a hand-rolled double injected through
///   `myCompetitionsRepositoryProvider` (no mocktail dependency). It owns a
///   mutable in-memory list, applies a configurable fetch latency (so the
///   loading state is observable), can fail the first N fetches (so the error
///   and retry-recovery flow is exercised) and logs every call.
/// * Screens are rendered through a *local* [GoRouter] whose
///   `initialLocation` is either `/my-competitions` (card-tap integration) or
///   `/my-competitions/<id>` (direct deep-link). The production `appRouter` is
///   never used because it boots at `/splash` and schedules a 3-second timer.
/// * The local router mirrors production route placement: the detail route and
///   the update-status route are full-screen routes pushed above the shell on
///   the root navigator (`parentNavigatorKey`).
/// * Assertions are scoped to a single widget ([CompetitionDetailHeader],
///   [CompetitionMetadataChips], [CompetitionDetailsGrid], [PrizePoolCard],
///   [RegistrationDeadlineSection], [CompetitionBottomActions]) whenever a
///   value (the title, "Open"/"Closed") could appear in more than one place.
/// * Tests asserting RELATIVE time copy ('10 days left', 'Registration
///   closed') derive their deadlines from `DateTime.now()` inside the test;
///   only absolute display strings (e.g. `28 Mar 2026`) use fixed dates.
library;

import 'package:app/features/my_competitions/data/my_competitions_repository.dart';
import 'package:app/features/my_competitions/domain/competition_participation.dart';
import 'package:app/features/my_competitions/presentation/providers/my_competitions_providers.dart';
import 'package:app/features/my_competitions/presentation/screen/competition_detail_screen.dart';
import 'package:app/features/my_competitions/presentation/screen/my_competitions_screen.dart';
import 'package:app/features/my_competitions/presentation/screen/update_status_screen.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_bottom_actions.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_detail_header.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_details_grid.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_error_state.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_metadata_chips.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_organizer_section.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_poster.dart';
import 'package:app/features/my_competitions/presentation/widgets/prize_pool_card.dart';
import 'package:app/features/my_competitions/presentation/widgets/registration_deadline_section.dart';
import 'package:app/features/my_competitions/presentation/widgets/status_badge.dart';
import 'package:app/features/my_competitions/presentation/widgets/status_selection_card.dart';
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

  /// When `true`, [setBookmark] throws instead of persisting the change, so
  /// callers can exercise the optimistic-rollback + error-snackbar path.
  bool throwOnSetBookmark;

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
// Fixtures
// ---------------------------------------------------------------------------

/// Builds a participation carrying every detail-screen field with realistic
/// values. Pass `null` overrides to exercise the placeholder fallbacks.
///
/// `registrationDeadline` defaults to `null` (registration then derives to
/// closed); tests wanting an open registration pass a deadline derived from
/// `DateTime.now()` or an explicit [RegistrationStatus].
CompetitionParticipation _participation({
  String id = 'participation-1',
  String competitionId = 'competition-1',
  String title = 'Telkom UI/UX Design Challenge',
  ParticipationStatus status = ParticipationStatus.planned,
  String? posterUrl = '',
  String? description = 'A national design competition for students.',
  String? organizer = 'Telkom University',
  String? teamSize = '2–3 members',
  String? prizePool,
  String? prizeDescription,
  DateTime? registrationDeadline,
  CompetitionMode? mode = CompetitionMode.online,
  CompetitionFormat? format = CompetitionFormat.team,
  CompetitionLevel? level = CompetitionLevel.national,
  RegistrationStatus? registrationStatus,
  String? category = 'UI/UX Design',
  int? year = 2026,
  bool isBookmarked = false,
}) {
  return CompetitionParticipation(
    id: id,
    userId: 'user-1',
    competitionId: competitionId,
    title: title,
    posterUrl: posterUrl,
    status: status,
    registrationDeadline: registrationDeadline,
    mode: mode,
    category: category,
    year: year,
    description: description,
    organizer: organizer,
    teamSize: teamSize,
    prizePool: prizePool,
    prizeDescription: prizeDescription,
    format: format,
    level: level,
    registrationStatus: registrationStatus,
    isBookmarked: isBookmarked,
  );
}

// ---------------------------------------------------------------------------
// Harness
// ---------------------------------------------------------------------------

/// Local router mirroring the app's "My Competitions" branch plus the two
/// full-screen routes pushed above the shell through the root navigator key.
///
/// The global `appRouter` is deliberately avoided: it starts at `/splash` and
/// schedules a 3-second timer that would keep `pumpAndSettle` busy.
GoRouter _testRouter({String initialLocation = '/my-competitions'}) {
  final rootKey = GlobalKey<NavigatorState>(debugLabel: 'test-root');

  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: initialLocation,
    routes: <RouteBase>[
      GoRoute(
        path: '/my-competitions',
        builder: (BuildContext context, GoRouterState state) =>
            const MyCompetitionsScreen(),
      ),
      GoRoute(
        path: '/my-competitions/:competitionId',
        parentNavigatorKey: rootKey,
        builder: (BuildContext context, GoRouterState state) =>
            CompetitionDetailScreen(
              competitionId: state.pathParameters['competitionId']!,
            ),
      ),
      GoRoute(
        path: '/my-competitions/:competitionId/update-status',
        parentNavigatorKey: rootKey,
        builder: (BuildContext context, GoRouterState state) {
          final extra = state.extra;
          return UpdateStatusScreen(
            participation: extra is CompetitionParticipation ? extra : null,
          );
        },
      ),
    ],
  );
}

/// Pumps a [ProviderScope] with [repository] injected and a local router.
Future<void> _pumpApp(
  WidgetTester tester, {
  required MyCompetitionsRepository repository,
  String initialLocation = '/my-competitions',
}) {
  return tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        myCompetitionsRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp.router(
        routerConfig: _testRouter(initialLocation: initialLocation),
      ),
    ),
  );
}

/// Pumps the detail route directly for [competitionId] (deep-link style).
Future<void> _pumpDetail(
  WidgetTester tester, {
  required MyCompetitionsRepository repository,
  String competitionId = 'competition-1',
}) {
  return _pumpApp(
    tester,
    repository: repository,
    initialLocation: '/my-competitions/$competitionId',
  );
}

/// The pinned bottom action bar of the detail screen.
Finder _bottomBar() => find.byType(CompetitionBottomActions);

/// The informational registration button inside the bottom action bar.
Finder _registrationButton() =>
    find.descendant(of: _bottomBar(), matching: find.byType(FilledButton));

/// The enabled "Manage Status" action inside the bottom action bar.
Finder _manageStatusButton() =>
    find.widgetWithText(OutlinedButton, 'Manage Status');

/// The single metadata-chips row of the detail screen.
Finder _metadataChips() => find.byType(CompetitionMetadataChips);

/// Taps the [StatusSelectionCard] for [status] on the update-status screen
/// (scrolling it into view first).
Future<void> _selectStatus(
  WidgetTester tester,
  ParticipationStatus status,
) async {
  final option = find.widgetWithText(StatusSelectionCard, status.label);
  await tester.ensureVisible(option);
  await tester.pumpAndSettle();
  await tester.tap(option);
  await tester.pumpAndSettle();
}

/// The [StatusBadge] currently rendered by the detail screen.
StatusBadge _detailBadge(WidgetTester tester) =>
    tester.widget<StatusBadge>(find.byType(StatusBadge));

void main() {
  testWidgets('loading state shows a spinner, then the detail content', (
    WidgetTester tester,
  ) async {
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(
        items: [_participation()],
        fetchLatency: const Duration(milliseconds: 300),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Telkom UI/UX Design Challenge'), findsNothing);

    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(CompetitionDetailScreen), findsOneWidget);
    expect(find.text('Telkom UI/UX Design Challenge'), findsWidgets);
    expect(find.byType(RegistrationDeadlineSection), findsOneWidget);
  });

  testWidgets(
    'header renders the uppercased category, title, year and poster placeholder',
    (WidgetTester tester) async {
      await _pumpDetail(
        tester,
        repository: FakeMyCompetitionsRepository(items: [_participation()]),
      );
      await tester.pumpAndSettle();

      final header = find.byType(CompetitionDetailHeader);
      expect(header, findsOneWidget);
      // The header uppercases the category; the chip shows the raw value.
      expect(
        find.descendant(of: header, matching: find.text('UI/UX DESIGN')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: header,
          matching: find.text('Telkom UI/UX Design Challenge'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: header, matching: find.text('2026')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: header,
          matching: find.byIcon(Icons.arrow_back_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: header,
          matching: find.byIcon(Icons.bookmark_border_rounded),
        ),
        findsOneWidget,
      );

      // Empty poster url -> placeholder, never a network image.
      final poster = find.byType(CompetitionPoster);
      expect(poster, findsOneWidget);
      expect(
        find.descendant(
          of: poster,
          matching: find.byIcon(Icons.emoji_events_outlined),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: poster, matching: find.byType(Image)),
        findsNothing,
      );
    },
  );

  testWidgets('description, metadata chips and organizer line are rendered', (
    WidgetTester tester,
  ) async {
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(
        items: [
          _participation(
            description: 'A national design competition for students.',
            registrationStatus: RegistrationStatus.open,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('A national design competition for students.'),
      findsOneWidget,
    );

    final chips = _metadataChips();
    expect(chips, findsOneWidget);
    for (final label in <String>['UI/UX Design', 'Open', 'National']) {
      expect(
        find.descendant(of: chips, matching: find.text(label)),
        findsOneWidget,
        reason: 'missing metadata chip "$label"',
      );
    }

    expect(_detailBadge(tester).status, ParticipationStatus.planned);

    final organizerSection = find.byType(CompetitionOrganizerSection);
    expect(organizerSection, findsOneWidget);
    expect(
      find.descendant(
        of: organizerSection,
        matching: find.textContaining('Organized by'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: organizerSection,
        matching: find.textContaining('Telkom University'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('details grid shows values with N/A and Individual fallbacks', (
    WidgetTester tester,
  ) async {
    // Populated fixture: mode online, team format, explicit team size.
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(items: [_participation()]),
    );
    await tester.pumpAndSettle();

    final grid = find.byType(CompetitionDetailsGrid);
    expect(grid, findsOneWidget);
    for (final label in <String>['Mode', 'Format', 'Team size']) {
      expect(
        find.descendant(of: grid, matching: find.text(label)),
        findsOneWidget,
        reason: 'missing grid label "$label"',
      );
    }
    for (final value in <String>['Online', 'Team', '2–3 members']) {
      expect(
        find.descendant(of: grid, matching: find.text(value)),
        findsOneWidget,
        reason: 'missing grid value "$value"',
      );
    }

    // Unknown mode/format/team size -> neutral N/A on all three cards.
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(
        items: [_participation(mode: null, format: null, teamSize: null)],
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(CompetitionDetailsGrid),
        matching: find.text('N/A'),
      ),
      findsNWidgets(3),
    );

    // Individual format without an explicit team size -> "Individual".
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(
        items: [
          _participation(
            mode: null,
            format: CompetitionFormat.individual,
            teamSize: null,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    final individualGrid = find.byType(CompetitionDetailsGrid);
    // "Individual" appears twice on purpose: once as the Format card value
    // (CompetitionFormat.individual.label) and once as the Team size fallback
    // for a null teamSize. Exactly one N/A slot (the null mode) remains, so
    // the pair of counts pins the team-size fallback to `Individual`.
    expect(
      find.descendant(of: individualGrid, matching: find.text('Individual')),
      findsNWidgets(2),
    );
    expect(
      find.descendant(of: individualGrid, matching: find.text('N/A')),
      findsOneWidget,
      reason: 'only the null mode falls back to N/A',
    );
  });

  testWidgets('prize pool card shows values and the not-announced fallbacks', (
    WidgetTester tester,
  ) async {
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(
        items: [
          _participation(
            prizePool: 'IDR 10,000,000',
            prizeDescription: '1st place IDR 5,000,000',
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    final card = find.byType(PrizePoolCard);
    expect(card, findsOneWidget);
    expect(
      find.descendant(of: card, matching: find.text('Total Prize Pool')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('IDR 10,000,000')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('1st place IDR 5,000,000')),
      findsOneWidget,
    );

    // No prize data -> both explicit placeholder copies.
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(items: [_participation()]),
    );
    await tester.pumpAndSettle();

    final emptyCard = find.byType(PrizePoolCard);
    expect(
      find.descendant(
        of: emptyCard,
        matching: find.text('Prize details not announced'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: emptyCard,
        matching: find.text(
          'Award breakdown has not been provided by the organizer.',
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('registration deadline section renders the date and TBD copy', (
    WidgetTester tester,
  ) async {
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(
        items: [_participation(registrationDeadline: DateTime(2026, 3, 28))],
      ),
    );
    await tester.pumpAndSettle();

    final section = find.byType(RegistrationDeadlineSection);
    expect(section, findsOneWidget);
    expect(
      find.descendant(
        of: section,
        matching: find.text('Registration & deadline'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: section,
        matching: find.text('Registration deadline'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: section, matching: find.text('28 Mar 2026')),
      findsOneWidget,
    );

    // Missing deadline -> placeholder copy from the shared formatters.
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(items: [_participation()]),
    );
    await tester.pumpAndSettle();

    final tbdSection = find.byType(RegistrationDeadlineSection);
    expect(
      find.descendant(of: tbdSection, matching: find.text('Date TBD')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: tbdSection,
        matching: find.text('No deadline provided'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('time remaining derives from now: days left and closed', (
    WidgetTester tester,
  ) async {
    // Relative copy must be derived from the test's own clock, never fixed.
    final now = DateTime.now();

    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(
        items: [
          _participation(
            registrationDeadline: now.add(const Duration(days: 10)),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    final section = find.byType(RegistrationDeadlineSection);
    expect(
      find.descendant(of: section, matching: find.text('Time remaining')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: section, matching: find.text('10 days left')),
      findsOneWidget,
    );

    // A deadline one day in the past is closed.
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(
        items: [
          _participation(
            registrationDeadline: now.subtract(const Duration(days: 1)),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(RegistrationDeadlineSection),
        matching: find.text('Registration closed'),
      ),
      findsOneWidget,
    );
    expect(find.text('Registration Closed'), findsOneWidget);
  });

  testWidgets(
    'registration status derives from the deadline and explicit wins',
    (WidgetTester tester) async {
      final now = DateTime.now();

      // Future deadline -> derived open.
      await _pumpDetail(
        tester,
        repository: FakeMyCompetitionsRepository(
          items: [
            _participation(
              registrationDeadline: now.add(const Duration(days: 5)),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: _metadataChips(), matching: find.text('Open')),
        findsOneWidget,
      );
      final openButton = tester.widget<FilledButton>(_registrationButton());
      expect(openButton.onPressed, isNull);
      expect(
        find.descendant(
          of: _bottomBar(),
          matching: find.text('Registration Open'),
        ),
        findsOneWidget,
      );

      // Past deadline -> derived closed.
      await _pumpDetail(
        tester,
        repository: FakeMyCompetitionsRepository(
          items: [
            _participation(
              registrationDeadline: now.subtract(const Duration(days: 2)),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: _metadataChips(), matching: find.text('Closed')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _bottomBar(),
          matching: find.text('Registration Closed'),
        ),
        findsOneWidget,
      );

      // Explicit status wins even with a past deadline.
      await _pumpDetail(
        tester,
        repository: FakeMyCompetitionsRepository(
          items: [
            _participation(
              registrationDeadline: now.subtract(const Duration(days: 2)),
              registrationStatus: RegistrationStatus.open,
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: _metadataChips(), matching: find.text('Open')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _bottomBar(),
          matching: find.text('Registration Open'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'bottom actions keep Manage Status enabled and registration disabled',
    (WidgetTester tester) async {
      final now = DateTime.now();

      // Open fixture.
      await _pumpDetail(
        tester,
        repository: FakeMyCompetitionsRepository(
          items: [
            _participation(
              registrationDeadline: now.add(const Duration(days: 5)),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(_manageStatusButton(), findsOneWidget);
      expect(
        tester.widget<OutlinedButton>(_manageStatusButton()).onPressed,
        isNotNull,
      );
      expect(
        tester.widget<FilledButton>(_registrationButton()).onPressed,
        isNull,
      );

      // Closed fixture: the informational button stays disabled too.
      await _pumpDetail(
        tester,
        repository: FakeMyCompetitionsRepository(
          items: [
            _participation(
              registrationDeadline: now.subtract(const Duration(days: 5)),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.widget<OutlinedButton>(_manageStatusButton()).onPressed,
        isNotNull,
      );
      expect(
        tester.widget<FilledButton>(_registrationButton()).onPressed,
        isNull,
      );
      expect(
        find.descendant(
          of: _bottomBar(),
          matching: find.text('Registration Closed'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Manage Status round-trip updates the badge and confirms with a snackbar',
    (WidgetTester tester) async {
      final repository = FakeMyCompetitionsRepository(
        items: [_participation()],
      );
      await _pumpDetail(tester, repository: repository);
      await tester.pumpAndSettle();

      expect(_detailBadge(tester).status, ParticipationStatus.planned);

      await tester.tap(_manageStatusButton());
      await tester.pumpAndSettle();

      expect(find.byType(UpdateStatusScreen), findsOneWidget);
      expect(find.text('Choose a status'), findsOneWidget);

      await _selectStatus(tester, ParticipationStatus.preparing);
      await tester.tap(find.widgetWithText(FilledButton, 'Save Changes'));
      await tester.pumpAndSettle();

      // Back on the detail screen with the persisted status and confirmation.
      expect(find.byType(UpdateStatusScreen), findsNothing);
      expect(find.byType(CompetitionDetailScreen), findsOneWidget);
      expect(_detailBadge(tester).status, ParticipationStatus.preparing);
      expect(find.text('Status updated to Preparing.'), findsOneWidget);
      expect(
        repository.calls,
        contains('updateStatus:participation-1:preparing'),
      );

      // Let the SnackBar auto-dismiss so no timer outlives the test.
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Status updated to Preparing.'), findsNothing);
    },
  );

  testWidgets(
    'bookmark tap flips the icon optimistically and keeps the status',
    (WidgetTester tester) async {
      final repository = FakeMyCompetitionsRepository(
        items: [_participation()],
      );
      await _pumpDetail(tester, repository: repository);
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.bookmark_border_rounded), findsOneWidget);
      expect(find.byIcon(Icons.bookmark_rounded), findsNothing);

      await tester.tap(find.byIcon(Icons.bookmark_border_rounded));
      // Single frame: the flip is already visible, before the write completes.
      await tester.pump();

      expect(find.byIcon(Icons.bookmark_rounded), findsOneWidget);
      expect(find.byIcon(Icons.bookmark_border_rounded), findsNothing);

      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.bookmark_rounded), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(repository.calls, contains('setBookmark:participation-1:true'));
      // The personal participation status is untouched by the bookmark write.
      expect(_detailBadge(tester).status, ParticipationStatus.planned);
    },
  );

  testWidgets(
    'bookmark failure reverts the icon and shows the error snackbar',
    (WidgetTester tester) async {
      final repository = FakeMyCompetitionsRepository(
        items: [_participation()],
      );
      await _pumpDetail(tester, repository: repository);
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.bookmark_border_rounded), findsOneWidget);
      expect(find.byIcon(Icons.bookmark_rounded), findsNothing);

      repository.throwOnSetBookmark = true;

      await tester.tap(find.byIcon(Icons.bookmark_border_rounded));
      await tester.pumpAndSettle();

      // The optimistic flip was rolled back and the failure was surfaced.
      expect(
        find.text('Could not update bookmark. Please try again.'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.bookmark_border_rounded), findsOneWidget);
      expect(find.byIcon(Icons.bookmark_rounded), findsNothing);
      expect(repository.calls, contains('setBookmark:participation-1:true'));
      // The personal participation status is untouched by the failed write.
      expect(_detailBadge(tester).status, ParticipationStatus.planned);

      // Let the SnackBar auto-dismiss so no timer outlives the test.
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(
        find.text('Could not update bookmark. Please try again.'),
        findsNothing,
      );
    },
  );

  testWidgets('card tap opens the detail and back returns to the list', (
    WidgetTester tester,
  ) async {
    await _pumpApp(
      tester,
      repository: FakeMyCompetitionsRepository(
        items: [_participation(title: 'Alpha Hackathon')],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MyCompetitionsScreen), findsOneWidget);
    expect(find.byType(CompetitionDetailScreen), findsNothing);

    await tester.tap(find.text('Alpha Hackathon'));
    await tester.pumpAndSettle();

    expect(find.byType(CompetitionDetailScreen), findsOneWidget);
    expect(find.text('Competition not found.'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(CompetitionDetailHeader),
        matching: find.text('Alpha Hackathon'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    expect(find.byType(CompetitionDetailScreen), findsNothing);
    expect(find.byType(MyCompetitionsScreen), findsOneWidget);
    expect(find.widgetWithText(AppBar, 'My Competitions'), findsOneWidget);
  });

  testWidgets('unknown competition id shows the not-found state', (
    WidgetTester tester,
  ) async {
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(items: [_participation()]),
      competitionId: 'does-not-exist',
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Competition not found.'), findsOneWidget);
    expect(find.widgetWithText(AppBar, 'Competition Detail'), findsOneWidget);
    expect(find.byIcon(Icons.emoji_events_outlined), findsOneWidget);
    expect(find.text('Telkom UI/UX Design Challenge'), findsNothing);
    expect(find.byType(CompetitionBottomActions), findsNothing);
  });

  testWidgets('fetch failure shows the error state and Try Again recovers', (
    WidgetTester tester,
  ) async {
    final repository = FakeMyCompetitionsRepository(
      items: [_participation()],
      failFetchAttempts: 1,
    );
    await _pumpDetail(tester, repository: repository);
    await tester.pumpAndSettle();

    expect(find.byType(CompetitionErrorState), findsOneWidget);
    expect(find.text('Unable to load competitions.'), findsOneWidget);
    expect(find.text('Please try again.'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Try Again'), findsOneWidget);
    expect(find.byType(CompetitionBottomActions), findsNothing);

    await tester.tap(find.text('Try Again'));
    await tester.pumpAndSettle();

    expect(find.byType(CompetitionErrorState), findsNothing);
    expect(find.byType(CompetitionDetailScreen), findsOneWidget);
    expect(find.text('Telkom UI/UX Design Challenge'), findsWidgets);
    expect(find.byType(RegistrationDeadlineSection), findsOneWidget);
    expect(
      repository.calls.where((call) => call == 'fetchParticipations').length,
      2,
    );
  });

  testWidgets('long title on a small 320x568 screen scrolls without overflow', (
    WidgetTester tester,
  ) async {
    const longTitle =
        'National Digital Innovation Championship with an Extremely Long '
        'Multi-Stage Competition Name That Wraps Across Several Lines 2026';

    tester.view.physicalSize = const Size(320 * 3, 568 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(
        items: [_participation(title: longTitle)],
      ),
    );
    await tester.pumpAndSettle();

    // Collected first so the scroll assertions below run (and report) before
    // the final takeException() checks; a layout regression still fails.
    final initialException = tester.takeException();

    for (var step = 0; step < 6; step++) {
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: 'scrolling step $step must not overflow',
      );
    }

    // The long title wraps in both the header and the organizer heading.
    expect(find.text(longTitle), findsNWidgets(2));
    // The last section is reachable and the pinned bottom action stays inside
    // the small viewport.
    expect(find.text('Registration & deadline'), findsOneWidget);
    final manageRect = tester.getRect(_manageStatusButton());
    expect(manageRect.top, greaterThanOrEqualTo(0.0));
    expect(manageRect.bottom, lessThanOrEqualTo(568.0));

    expect(
      initialException,
      isNull,
      reason: 'initial layout on a 320x568 screen',
    );
  });
}
