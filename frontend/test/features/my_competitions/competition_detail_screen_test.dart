/// Widget tests for the full-screen Competition Detail screen (Competition
/// Detail spec §4–§19, v2 layout).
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
///   [RegistrationDeadlineSection], [CompetitionDateRows],
///   [AboutCompetitionSection], [RegistrationInformationSection],
///   [OrganizerCard], [CompetitionBottomActions]) whenever a value (the
///   title, "Open"/"Closed", the description, `Date TBD`) could appear in more
///   than one place. The v2 layout renders the description twice (intro
///   paragraph + About section) and can render `Date TBD` three times
///   (registration deadline, both date rows, undated timeline entries).
/// * SnackBars are asserted through [SnackBar]-scoped finders because the
///   copy a tapped widget surfaces can also exist inside the widget itself.
/// * Tests asserting RELATIVE time copy ('10 days left', 'Registration
///   closed') derive their deadlines from `DateTime.now()` inside the test;
///   only absolute display strings (e.g. `28 Mar 2026`) use fixed dates.
library;

import 'package:app/core/notifications/deadline_notification_service.dart';
import 'package:app/features/bookmarks/presentation/screen/bookmarks_screen.dart';
import 'package:app/features/team_finder/presentation/screen/team_finder_screen.dart';
import 'package:app/features/my_competitions/data/mock_deadline_reminder_repository.dart';
import 'package:app/features/my_competitions/data/my_competitions_repository.dart';
import 'package:app/features/my_competitions/domain/competition_participation.dart';
import 'package:app/features/my_competitions/domain/competition_timeline_item.dart';
import 'package:app/features/my_competitions/domain/team_preview.dart';
import 'package:app/features/my_competitions/presentation/providers/deadline_reminder_providers.dart';
import 'package:app/features/my_competitions/presentation/providers/my_competitions_providers.dart';
import 'package:app/features/my_competitions/presentation/screen/competition_detail_screen.dart';
import 'package:app/features/my_competitions/presentation/screen/deadline_reminder_screen.dart';
import 'package:app/features/my_competitions/presentation/screen/my_competitions_screen.dart';
import 'package:app/features/my_competitions/presentation/screen/update_status_screen.dart';
import 'package:app/features/my_competitions/presentation/widgets/about_competition_section.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_bottom_actions.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_date_rows.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_detail_header.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_details_grid.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_error_state.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_metadata_chips.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_organizer_section.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_poster.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_timeline.dart';
import 'package:app/features/my_competitions/presentation/widgets/deadline_reminder_card.dart';
import 'package:app/features/my_competitions/presentation/widgets/eligibility_section.dart';
import 'package:app/features/my_competitions/presentation/widgets/find_your_team_section.dart';
import 'package:app/features/my_competitions/presentation/widgets/organizer_card.dart';
import 'package:app/features/my_competitions/presentation/widgets/prize_pool_card.dart';
import 'package:app/features/my_competitions/presentation/widgets/registration_deadline_section.dart';
import 'package:app/features/my_competitions/presentation/widgets/registration_information_section.dart';
import 'package:app/features/my_competitions/presentation/widgets/saved_competitions_button.dart';
import 'package:app/features/my_competitions/presentation/widgets/status_badge.dart';
import 'package:app/features/my_competitions/presentation/widgets/status_selection_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'deadline_reminder_fakes.dart';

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
  // v2 detail fields (spec §10–§19).
  String? organizerLogoUrl,
  String? organizerDescription,
  DateTime? finalSubmissionDate,
  DateTime? competitionDate,
  String? registrationFee,
  String? registrationMethod,
  String? registrationUrl,
  String? theme,
  List<String> objectives = const <String>[],
  List<String> fields = const <String>[],
  List<String> deliverables = const <String>[],
  List<String> eligibility = const <String>[],
  List<CompetitionTimelineItem> timeline = const <CompetitionTimelineItem>[],
  List<TeamPreview> teamPreviews = const <TeamPreview>[],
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
    organizerLogoUrl: organizerLogoUrl,
    organizerDescription: organizerDescription,
    finalSubmissionDate: finalSubmissionDate,
    competitionDate: competitionDate,
    registrationFee: registrationFee,
    registrationMethod: registrationMethod,
    registrationUrl: registrationUrl,
    theme: theme,
    objectives: objectives,
    fields: fields,
    deliverables: deliverables,
    eligibility: eligibility,
    timeline: timeline,
    teamPreviews: teamPreviews,
  );
}

// ---------------------------------------------------------------------------
// Harness
// ---------------------------------------------------------------------------

/// Local router mirroring the app's "My Competitions" branch plus the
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
        path: '/bookmarks',
        parentNavigatorKey: rootKey,
        builder: (BuildContext context, GoRouterState state) =>
            const BookmarksScreen(),
      ),
      GoRoute(
        path: '/team-finder',
        parentNavigatorKey: rootKey,
        builder: (BuildContext context, GoRouterState state) =>
            TeamFinderScreen(initialQuery: state.uri.queryParameters['q']),
      ),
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
      GoRoute(
        path: '/my-competitions/:competitionId/deadline-reminder',
        parentNavigatorKey: rootKey,
        builder: (BuildContext context, GoRouterState state) =>
            DeadlineReminderScreen(
              competitionId: state.pathParameters['competitionId']!,
            ),
      ),
    ],
  );
}

/// Pumps a [ProviderScope] with [repository] and stubbed Deadline Reminder
/// dependencies, plus a local router.
///
/// [notificationService] defaults to a plain [FakeDeadlineNotificationService];
/// pass a configured one to steer the scheduling outcome observed by the
/// detail screen's post-save snackbar.
Future<void> _pumpApp(
  WidgetTester tester, {
  required MyCompetitionsRepository repository,
  String initialLocation = '/my-competitions',
  FakeDeadlineNotificationService? notificationService,
}) {
  return tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        myCompetitionsRepositoryProvider.overrideWithValue(repository),
        deadlineReminderRepositoryProvider.overrideWithValue(
          MockDeadlineReminderRepository(
            latency: Duration.zero,
            mutationLatency: Duration.zero,
          ),
        ),
        deadlineNotificationServiceProvider.overrideWithValue(
          notificationService ?? FakeDeadlineNotificationService(),
        ),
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

/// The visible SnackBar copy matching [text].
///
/// v2 feedback copy can also exist inside the tapped widget itself, so
/// unfiltered `find.text` assertions are ambiguous.
Finder _snackBarText(String text) =>
    find.descendant(of: find.byType(SnackBar), matching: find.text(text));

/// Scrolls [finder] into view, taps it and waits for animations.
Future<void> _tapAfterScrolling(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Lets the current SnackBar time out.
///
/// `ScaffoldMessenger` queues SnackBars, so a second tap would otherwise only
/// surface the first message.
Future<void> _dismissSnackBar(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 4));
  await tester.pumpAndSettle();
  expect(find.byType(SnackBar), findsNothing);
}

/// The v3 section dividers of the detail screen, in tree order.
///
/// The date-rows card renders its own internal divider; it is excluded so the
/// count reflects only the dividers between detail sections.
List<Element> _sectionDividers(WidgetTester tester) {
  return tester
      .elementList(
        find.descendant(
          of: find.byType(CompetitionDetailScreen),
          matching: find.byType(Divider),
        ),
      )
      .where(
        (element) =>
            element.findAncestorWidgetOfExactType<CompetitionDateRows>() ==
            null,
      )
      .toList();
}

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
    'header renders the centered app name, uppercased category, title and year',
    (WidgetTester tester) async {
      await _pumpDetail(
        tester,
        repository: FakeMyCompetitionsRepository(items: [_participation()]),
      );
      await tester.pumpAndSettle();

      final header = find.byType(CompetitionDetailHeader);
      expect(header, findsOneWidget);
      // v2 header: the poster banner was removed; the centered application
      // name took its place.
      expect(
        find.descendant(
          of: header,
          matching: find.text('Telkom-In-Competition'),
        ),
        findsOneWidget,
      );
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

      // No poster banner anywhere on the v2 detail screen.
      expect(find.byType(CompetitionPoster), findsNothing);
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

    // v2 renders the description twice: the intro paragraph above the chips
    // and the copy inside the About the competition section.
    expect(
      find.text('A national design competition for students.'),
      findsNWidgets(2),
    );
    expect(
      find.descendant(
        of: find.byType(AboutCompetitionSection),
        matching: find.text('A national design competition for students.'),
      ),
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

    // Missing deadline -> placeholder copy from the shared formatters. The
    // finder stays scoped to the section because v2 can also render `Date TBD`
    // in the date rows and in undated timeline entries.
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
      expect(openButton.onPressed, isNotNull);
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
    'bottom actions enable registration when open and disable it when closed',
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
        isNotNull,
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

    // The poster-less card renders the title twice (title row plus gradient
    // fallback poster); either hit sits inside the card's InkWell.
    await tester.tap(find.text('Alpha Hackathon').first);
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

  testWidgets('date rows render the final submission and competition dates', (
    WidgetTester tester,
  ) async {
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(
        items: [
          _participation(
            finalSubmissionDate: DateTime(2026, 4, 18),
            competitionDate: DateTime(2026, 4, 25),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    final card = find.byType(CompetitionDateRows);
    expect(card, findsOneWidget);
    for (final label in <String>['Final submission', 'Competition date']) {
      expect(
        find.descendant(of: card, matching: find.text(label)),
        findsOneWidget,
        reason: 'missing date row label "$label"',
      );
    }
    expect(
      find.descendant(of: card, matching: find.text('18 Apr 2026')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('25 Apr 2026')),
      findsOneWidget,
    );

    // Missing dates -> placeholder inside the same card. Scoped because the
    // registration section renders its own `Date TBD` for a null deadline.
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(items: [_participation()]),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(CompetitionDateRows),
        matching: find.text('Date TBD'),
      ),
      findsNWidgets(2),
    );
  });

  testWidgets(
    'about section renders theme, objectives, fields and deliverables',
    (WidgetTester tester) async {
      const description = 'A national design competition for students.';
      const theme = 'Inclusive digital competition experiences';

      await _pumpDetail(
        tester,
        repository: FakeMyCompetitionsRepository(
          items: [
            _participation(
              description: description,
              theme: theme,
              objectives: const <String>['Understand a defined user problem.'],
              fields: const <String>['Product design.'],
              deliverables: const <String>['Research summary.'],
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      final section = find.byType(AboutCompetitionSection);
      expect(section, findsOneWidget);
      expect(
        find.descendant(
          of: section,
          matching: find.text('About the competition'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: section, matching: find.text(description)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: section, matching: find.text('Theme / challenge')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: section, matching: find.text(theme)),
        findsOneWidget,
      );
      for (final heading in <String>[
        'Objectives',
        'Fields',
        'Required deliverables',
      ]) {
        expect(
          find.descendant(of: section, matching: find.text(heading)),
          findsOneWidget,
          reason: 'missing about heading "$heading"',
        );
      }
      // v3: the small red-dot indicator was removed; every list item is an
      // indented plain Text row (no leading icon or marker widget).
      final sectionRect = tester.getRect(section);
      for (final item in <String>[
        'Understand a defined user problem.',
        'Product design.',
        'Research summary.',
      ]) {
        final itemFinder = find.descendant(
          of: section,
          matching: find.text(item),
        );
        expect(
          itemFinder,
          findsOneWidget,
          reason: 'missing about list item "$item"',
        );
        expect(
          tester.widget<Text>(itemFinder).data,
          item,
          reason: 'about list item "$item" must be plain Text',
        );
        expect(
          tester.getTopLeft(itemFinder).dx,
          closeTo(sectionRect.left + 16, 0.01),
          reason: 'about list item "$item" must be indented by 16px',
        );
      }

      // Every About input empty -> the whole section collapses.
      await _pumpDetail(
        tester,
        repository: FakeMyCompetitionsRepository(
          items: [_participation(description: null)],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('About the competition'), findsNothing);
    },
  );

  testWidgets('eligibility section renders one check per requirement', (
    WidgetTester tester,
  ) async {
    const requirements = <String>[
      'Active university student in Indonesia.',
      'Team of 2–3 participants.',
    ];

    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(
        items: [_participation(eligibility: requirements)],
      ),
    );
    await tester.pumpAndSettle();

    final section = find.byType(EligibilitySection);
    expect(section, findsOneWidget);
    expect(
      find.descendant(
        of: section,
        matching: find.text('Eligibility & requirements'),
      ),
      findsOneWidget,
    );
    for (final requirement in requirements) {
      expect(
        find.descendant(of: section, matching: find.text(requirement)),
        findsOneWidget,
        reason: 'missing eligibility requirement "$requirement"',
      );
    }
    expect(find.byIcon(Icons.check_circle_outline_rounded), findsNWidgets(2));

    // Empty list -> explicit placeholder copy, no check icons.
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(items: [_participation()]),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(EligibilitySection),
        matching: find.text('No eligibility requirements provided.'),
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.check_circle_outline_rounded), findsNothing);
  });

  testWidgets('timeline sorts ascending with undated entries last', (
    WidgetTester tester,
  ) async {
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(
        items: [
          _participation(
            // Deliberately out of order: the widget must not trust the input.
            timeline: <CompetitionTimelineItem>[
              CompetitionTimelineItem(
                title: 'Final Presentation',
                date: DateTime(2026, 4, 25),
              ),
              CompetitionTimelineItem(
                title: 'Registration Opens',
                date: DateTime(2026, 3, 1),
              ),
              CompetitionTimelineItem(title: 'Award Announcement'),
            ],
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    final timeline = find.byType(CompetitionTimeline);
    expect(timeline, findsOneWidget);
    expect(
      find.descendant(of: timeline, matching: find.text('Important timeline')),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Registration Opens'));
    await tester.pumpAndSettle();

    // Rendered order is the sorted order, not the fixture order.
    final registrationY = tester.getTopLeft(find.text('Registration Opens')).dy;
    final finalY = tester.getTopLeft(find.text('Final Presentation')).dy;
    final undatedY = tester.getTopLeft(find.text('Award Announcement')).dy;
    expect(
      registrationY,
      lessThan(finalY),
      reason: '1 March 2026 must render above 25 April 2026',
    );
    expect(finalY, lessThan(undatedY), reason: 'undated entries render last');
    // v3: timeline dates use the long formatter (e.g. '1 March 2026').
    expect(find.text('1 March 2026'), findsOneWidget);
    expect(
      find.descendant(of: timeline, matching: find.text('Date TBD')),
      findsOneWidget,
    );

    // Empty timeline -> placeholder copy.
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(items: [_participation()]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Timeline has not been provided.'), findsOneWidget);
  });

  testWidgets('find your team section renders team cards and the empty copy', (
    WidgetTester tester,
  ) async {
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(
        items: [
          _participation(
            teamPreviews: <TeamPreview>[
              const TeamPreview(
                name: 'Team Aurora',
                leaderName: 'Nadia A.',
                description:
                    'A simpler mobile journey for discovering student '
                    'competitions.',
                skills: <String>['Flutter', 'User Research'],
                memberCount: 2,
                maxMembers: 3,
                needs: 'Flutter Developer',
              ),
              const TeamPreview(
                name: 'Nexus Studio',
                leaderName: 'Raka P.',
                description:
                    'An accessible dashboard for first-time competition '
                    'participants.',
                skills: <String>['UI Design', 'Presentation'],
                memberCount: 3,
                maxMembers: 3,
              ),
            ],
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    final section = find.byType(FindYourTeamSection);
    expect(section, findsOneWidget);
    expect(
      find.descendant(of: section, matching: find.text('Find Your Team')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: section,
        matching: find.text(
          'Find participants with complementary skills or join a team that '
          'is recruiting.',
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: section,
        matching: find.text('FUTURE FEATURE — NOT REQUIRED FOR MVP'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: section, matching: find.text('Find Teammates')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: section, matching: find.text('Create Team')),
      findsOneWidget,
    );

    // Recruiting card: 'Open' status pill, member count and needs line.
    expect(find.text('Team Aurora'), findsOneWidget);
    expect(find.text('Led by Nadia A.'), findsOneWidget);
    expect(find.text('Flutter'), findsOneWidget);
    expect(find.text('User Research'), findsOneWidget);
    expect(find.text('2/3 members'), findsOneWidget);
    expect(find.text('Needs: Flutter Developer'), findsOneWidget);
    expect(
      find.descendant(of: section, matching: find.text('Open')),
      findsOneWidget,
    );

    // Full card: 'Full' pill, member count and 'Team complete', but no join
    // request anywhere except the single recruiting card's.
    expect(find.text('Nexus Studio'), findsOneWidget);
    expect(find.text('Led by Raka P.'), findsOneWidget);
    expect(find.text('Full'), findsOneWidget);
    expect(find.text('3/3 members'), findsOneWidget);
    expect(find.text('Team complete'), findsOneWidget);

    // v3: skill chips only -- the 'Skills' label line was removed.
    expect(
      find.descendant(of: section, matching: find.text('Skills')),
      findsNothing,
    );

    // One "View Team" per card; only the recruiting card offers a join request,
    // so the full card's copy is provably absent.
    expect(find.text('View Team'), findsNWidgets(2));
    expect(find.text('Request to Join'), findsOneWidget);

    // No team previews -> empty copy.
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(items: [_participation()]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Team Aurora'), findsNothing);
    expect(find.text('No team previews available yet.'), findsOneWidget);
  });

  testWidgets('find your team actions show the not-available snackbar', (
    WidgetTester tester,
  ) async {
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(
        items: [
          _participation(
            teamPreviews: <TeamPreview>[
              const TeamPreview(
                name: 'Team Aurora',
                leaderName: 'Nadia A.',
                description: 'A recruiting team.',
                skills: <String>['Flutter'],
                memberCount: 2,
                maxMembers: 3,
                needs: 'Flutter Developer',
              ),
            ],
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    await _tapAfterScrolling(
      tester,
      find.widgetWithText(OutlinedButton, 'Find Teammates'),
    );
    await tester.pumpAndSettle();
    expect(find.byType(TeamFinderScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await _tapAfterScrolling(
      tester,
      find.widgetWithText(FilledButton, 'Request to Join'),
    );
    await tester.pumpAndSettle();
    expect(find.byType(TeamFinderScreen), findsOneWidget);
  });

  testWidgets('deadline reminder card opens the Deadline Reminder screen', (
    WidgetTester tester,
  ) async {
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(items: [_participation()]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Remind me before deadline'), findsOneWidget);
    expect(find.text('Set a reminder before the deadline.'), findsOneWidget);

    await _tapAfterScrolling(tester, find.byType(DeadlineReminderCard));

    expect(find.byType(DeadlineReminderScreen), findsOneWidget);
    expect(find.text('Reminder timing'), findsOneWidget);
    expect(find.text('Reminder feature is not active yet.'), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(CompetitionDetailScreen), findsOneWidget);
    expect(find.byType(DeadlineReminderScreen), findsNothing);
    // Backing out without saving pops `null`: the detail screen stays silent.
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets(
    'saving a reminder shows the confirmation snackbar on the detail screen',
    (WidgetTester tester) async {
      await _pumpDetail(
        tester,
        repository: FakeMyCompetitionsRepository(
          items: [
            // A known registration deadline lets the fake scheduler report
            // success, which selects the plain confirmation copy.
            _participation(
              registrationDeadline: DateTime.now().add(
                const Duration(days: 30),
              ),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await _tapAfterScrolling(tester, find.byType(DeadlineReminderCard));
      await tester.pumpAndSettle();
      expect(find.byType(DeadlineReminderScreen), findsOneWidget);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Reminder'));
      await tester.pumpAndSettle();

      expect(find.byType(CompetitionDetailScreen), findsOneWidget);
      expect(find.byType(DeadlineReminderScreen), findsNothing);
      expect(_snackBarText('Reminder saved.'), findsOneWidget);
      await _dismissSnackBar(tester);
    },
  );

  testWidgets('a saved but unscheduled reminder shows the honest snackbar', (
    WidgetTester tester,
  ) async {
    await _pumpApp(
      tester,
      repository: FakeMyCompetitionsRepository(
        items: [
          // The deadline is in the future, but the injected fake reports
          // the schedule as failed: the reminder is saved without a
          // notification (e.g. the fire time was already past).
          _participation(
            registrationDeadline: DateTime.now().add(const Duration(days: 30)),
          ),
        ],
      ),
      initialLocation: '/my-competitions/competition-1',
      notificationService: FakeDeadlineNotificationService(
        scheduleResult: false,
      ),
    );
    await tester.pumpAndSettle();

    await _tapAfterScrolling(tester, find.byType(DeadlineReminderCard));
    await tester.pumpAndSettle();
    expect(find.byType(DeadlineReminderScreen), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Reminder'));
    await tester.pumpAndSettle();

    expect(find.byType(CompetitionDetailScreen), findsOneWidget);
    expect(find.byType(DeadlineReminderScreen), findsNothing);
    // The saved-but-unscheduled branch must own its honest copy instead of
    // collapsing into the plain 'Reminder saved.' confirmation.
    expect(
      _snackBarText('Reminder saved, but no notification was scheduled.'),
      findsOneWidget,
    );
    expect(_snackBarText('Reminder saved.'), findsNothing);
    await _dismissSnackBar(tester);
  });

  testWidgets('turning the reminder off shows the turned-off snackbar', (
    WidgetTester tester,
  ) async {
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(items: [_participation()]),
    );
    await tester.pumpAndSettle();

    await _tapAfterScrolling(tester, find.byType(DeadlineReminderCard));
    await tester.pumpAndSettle();
    expect(find.byType(DeadlineReminderScreen), findsOneWidget);

    // No reminder was saved yet, so the toggle starts OFF and saving turns the
    // reminder off.
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    await tester.tap(find.text('Save Reminder'));
    await tester.pumpAndSettle();

    expect(find.byType(CompetitionDetailScreen), findsOneWidget);
    expect(find.byType(DeadlineReminderScreen), findsNothing);
    expect(_snackBarText('Reminder turned off.'), findsOneWidget);
    await _dismissSnackBar(tester);
  });

  testWidgets('saved competitions button navigates to BookmarksScreen and back', (
    WidgetTester tester,
  ) async {
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(
        items: [_participation(isBookmarked: true)],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('View Saved Competitions'), findsOneWidget);

    await _tapAfterScrolling(tester, find.byType(SavedCompetitionsButton));

    expect(find.byType(BookmarksScreen), findsOneWidget);
    expect(find.text('Saved Competitions'), findsOneWidget);
    expect(find.byType(CompetitionDetailScreen), findsNothing);

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();

    expect(find.byType(CompetitionDetailScreen), findsOneWidget);
    expect(find.byType(BookmarksScreen), findsNothing);
  });

  testWidgets('organizer card shows the name and the fallback description', (
    WidgetTester tester,
  ) async {
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(
        items: [_participation(organizer: 'Telkom University')],
      ),
    );
    await tester.pumpAndSettle();

    final card = find.byType(OrganizerCard);
    expect(card, findsOneWidget);
    expect(
      find.descendant(of: card, matching: find.text('Organizer')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('Telkom University')),
      findsOneWidget,
    );
    // No organizer description and no logo URL -> placeholder copy + icon.
    expect(
      find.descendant(
        of: card,
        matching: find.text(
          'Organizer details will be provided with the competition data '
          'source.',
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: card,
        matching: find.byIcon(Icons.account_balance_rounded),
      ),
      findsOneWidget,
    );
    // v3: the placeholder is a plain icon -- no icon box and no ClipRRect.
    expect(
      find.descendant(of: card, matching: find.byType(ClipRRect)),
      findsNothing,
    );

    // Organizer-provided description wins over the fallback.
    const providedDescription =
        'Telkom University is a private university in Bandung.';
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(
        items: [
          _participation(
            organizer: 'Telkom University',
            organizerDescription: providedDescription,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    final populatedCard = find.byType(OrganizerCard);
    expect(
      find.descendant(
        of: populatedCard,
        matching: find.text(providedDescription),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: populatedCard,
        matching: find.text(
          'Organizer details will be provided with the competition data '
          'source.',
        ),
      ),
      findsNothing,
    );
  });

  testWidgets(
    'registration information renders provided values and placeholder copy',
    (WidgetTester tester) async {
      await _pumpDetail(
        tester,
        repository: FakeMyCompetitionsRepository(
          items: [_participation(registrationFee: 'Free')],
        ),
      );
      await tester.pumpAndSettle();

      final section = find.byType(RegistrationInformationSection);
      expect(section, findsOneWidget);
      for (final copy in <String>[
        'Registration information',
        'Registration fee',
        'Free',
        'Official registration method not provided',
        'Registration instructions are not available in the prototype data.',
        'Official registration link not available.',
      ]) {
        expect(
          find.descendant(of: section, matching: find.text(copy)),
          findsOneWidget,
          reason: 'missing registration copy "$copy"',
        );
      }
      // v3: the old 'Official registration method' label is gone, and the
      // link is a standalone caption row led by an info icon.
      expect(
        find.descendant(
          of: section,
          matching: find.text('Official registration method'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: section,
          matching: find.byIcon(Icons.info_outline_rounded),
        ),
        findsOneWidget,
      );

      // Provided variant: every value is echoed, the link as plain text.
      const url = 'https://telkomuniversity.ac.id/registration';
      await _pumpDetail(
        tester,
        repository: FakeMyCompetitionsRepository(
          items: [
            _participation(
              registrationFee: 'IDR 50,000',
              registrationMethod: 'Online registration form',
              registrationUrl: url,
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      final populatedSection = find.byType(RegistrationInformationSection);
      for (final copy in <String>[
        'IDR 50,000',
        'Online registration form',
        url,
      ]) {
        expect(
          find.descendant(of: populatedSection, matching: find.text(copy)),
          findsOneWidget,
          reason: 'missing provided registration value "$copy"',
        );
      }
      for (final placeholder in <String>[
        'Official registration method not provided',
        'Registration instructions are not available in the prototype data.',
        'Official registration link not available.',
      ]) {
        expect(find.text(placeholder), findsNothing);
      }

      // The link is display-only: tapping it must not navigate or throw.
      await tester.ensureVisible(find.text(url));
      await tester.pumpAndSettle();
      await tester.tap(find.text(url));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(CompetitionDetailScreen), findsOneWidget);
    },
  );

  testWidgets(
    'long title on a small 320x568 screen scrolls to the last section without '
    'overflow',
    (WidgetTester tester) async {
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

      // Drag until the v2 bottom-most section ('Registration information') is
      // painted, checking every step for overflows.
      final scrollable = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      for (var step = 0; step < 40; step++) {
        if (scrollable.position.pixels >= scrollable.position.maxScrollExtent) {
          break;
        }
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -400),
        );
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'scrolling step $step must not overflow',
        );
      }
      expect(
        scrollable.position.pixels,
        closeTo(scrollable.position.maxScrollExtent, 0.5),
        reason: 'the scroll must reach the very bottom of the page',
      );

      // The long title wraps in both the header and the organizer heading.
      expect(find.text(longTitle), findsNWidgets(2));

      // The bottom-most v2 sections are reachable inside the small viewport.
      final viewport = tester.getRect(find.byType(SingleChildScrollView));
      expect(
        viewport.overlaps(
          tester.getRect(find.text('Registration information')),
        ),
        isTrue,
        reason: '"Registration information" must be visible at the bottom',
      );
      expect(
        viewport.overlaps(
          tester.getRect(
            find.text('Official registration link not available.'),
          ),
        ),
        isTrue,
        reason: 'the last registration card must be visible',
      );

      // The pinned bottom action stays inside the small viewport.
      expect(_bottomBar(), findsOneWidget);
      final manageRect = tester.getRect(_manageStatusButton());
      expect(manageRect.top, greaterThanOrEqualTo(0.0));
      expect(manageRect.bottom, lessThanOrEqualTo(568.0));

      expect(
        initialException,
        isNull,
        reason: 'initial layout on a 320x568 screen',
      );
      expect(
        tester.takeException(),
        isNull,
        reason: 'no exception may remain after the full scroll',
      );
    },
  );

  testWidgets('section divider rhythm matches the v3 reference', (
    WidgetTester tester,
  ) async {
    // Fully populated fixture: About renders, so all 7 section dividers exist
    // (View Saved Competitions always renders its divider).
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(
        items: [
          _participation(
            theme: 'Inclusive digital competition experiences',
            objectives: const <String>['Understand a defined user problem.'],
            fields: const <String>['Product design.'],
            deliverables: const <String>['Research summary.'],
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    // The date-rows card owns exactly one internal divider; it is excluded
    // from the section-divider count below.
    expect(
      find.descendant(
        of: find.byType(CompetitionDateRows),
        matching: find.byType(Divider),
      ),
      findsOneWidget,
    );

    final dividers = _sectionDividers(tester);
    expect(
      dividers,
      hasLength(7),
      reason: 'one divider per section except Organizer (v3 reference)',
    );

    // The first section divider sits between the date rows and About.
    final firstDivider = find.byElementPredicate(
      (element) => element == dividers.first,
    );
    final dateRowsRect = tester.getRect(find.byType(CompetitionDateRows));
    final aboutRect = tester.getRect(find.byType(AboutCompetitionSection));
    expect(
      tester.getRect(firstDivider).top,
      greaterThan(dateRowsRect.bottom),
      reason: 'the first divider renders below the date-rows card',
    );
    expect(
      tester.getRect(firstDivider).bottom,
      lessThan(aboutRect.top),
      reason: 'the first divider renders above the About section',
    );

    // About hidden (description/theme null, all lists empty) -> 6 dividers.
    await _pumpDetail(
      tester,
      repository: FakeMyCompetitionsRepository(
        items: [_participation(description: null)],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AboutCompetitionSection), findsNothing);
    expect(
      _sectionDividers(tester),
      hasLength(6),
      reason: 'the divider above a hidden About section is not rendered',
    );
  });
}
