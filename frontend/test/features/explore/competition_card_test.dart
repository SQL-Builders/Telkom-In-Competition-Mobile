/// Widget tests for the shared [CompetitionCard] used by the explore feature.
///
/// Harness notes:
/// * The card is pumped inside a bare [MaterialApp]/[Scaffold] tree because its
///   default date meta item calls `MaterialLocalizations.formatMediumDate`; no
///   theme is needed since the card carries its own colors and text styles.
/// * Every fixture uses a `null` poster URL, so the gradient fallback poster is
///   always rendered and no network image is ever requested. The poster's year
///   text is the only place a bare year such as `2000` can appear:
///   `DefaultMaterialLocalizations.formatMediumDate` (the card's default date
///   meta item) renders weekday + month + day — `Sat, Jan 1` — and never
///   includes the year.
/// * The compact-phone case mirrors the surface-size technique of
///   `test/features/my_competitions/deadline_reminder_screen_test.dart`:
///   `physicalSize` is the logical size times the device pixel ratio and a
///   `takeException()` check catches any RenderFlex overflow.
library;

import 'package:app/features/explore/data/models/competition.dart';
import 'package:app/features/explore/presentation/widgets/competition_card.dart';
import 'package:app/features/my_competitions/domain/competition_participation.dart'
    show ParticipationStatus;
import 'package:app/features/my_competitions/presentation/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// ---------------------------------------------------------------------------
// Fixtures and harness
// ---------------------------------------------------------------------------

/// Builds the explore view-model rendered by the card.
Competition _competition({
  String id = 'competition-1',
  String title = 'Telkom UI/UX Design Challenge',
  String category = 'UI/UX Design',
  DateTime? deadline,
  CompetitionFormat format = CompetitionFormat.online,
  String? posterUrl,
}) {
  return Competition(
    id: id,
    title: title,
    category: category,
    description: '',
    keywords: const <String>[],
    deadline: deadline ?? DateTime(2026, 5, 5),
    format: format,
    posterUrl: posterUrl,
  );
}

/// Pumps [card] as the only child of a scrollable scaffold.
///
/// The scroll view keeps the vertical axis honest: a card taller than the
/// surface scrolls instead of overflowing, so the tests below only fail on a
/// horizontal RenderFlex overflow inside the card.
Future<void> _pumpCard(WidgetTester tester, Widget card) {
  return tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: card,
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('CompetitionCard', () {
    testWidgets('default fallback poster renders the deadline year', (
      WidgetTester tester,
    ) async {
      await _pumpCard(
        tester,
        CompetitionCard(
          competition: _competition(deadline: DateTime(2026, 5, 5)),
        ),
      );
      await tester.pumpAndSettle();

      // `deadline` is the only date source: the fallback poster must print its
      // year (the meta item prints `formatMediumDate`, which has no year).
      expect(find.text('2026'), findsOneWidget);
      expect(find.text('Tue, May 5'), findsOneWidget);
      expect(find.byType(CompetitionCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('showPosterYear hides the synthetic placeholder year when '
        'false', (WidgetTester tester) async {
      // Default (`showPosterYear: true`): the year is rendered.
      await _pumpCard(
        tester,
        CompetitionCard(
          competition: _competition(deadline: DateTime(2000, 1, 1)),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('2000'),
        findsOneWidget,
        reason: 'the default must still render the deadline year',
      );

      // Synthetic placeholder deadline with the flag off: the year must not
      // reach the poster, while the rest of the card stays untouched.
      await _pumpCard(
        tester,
        CompetitionCard(
          competition: _competition(deadline: DateTime(2000, 1, 1)),
          showPosterYear: false,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('2000'),
        findsNothing,
        reason: 'the synthetic placeholder year must be hidden',
      );
      expect(
        find.text('Telkom UI/UX Design Challenge'),
        findsNWidgets(2),
        reason: 'title row plus fallback poster',
      );
      expect(find.text('Sat, Jan 1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('320x568 worst case card renders without overflow', (
      WidgetTester tester,
    ) async {
      const longTitle =
          'National Digital Innovation Championship with an Extremely Long '
          'Multi-Stage Competition Name That Wraps Across Several Lines 2026';
      const longCategory = 'UI/UX Design';
      const longDateLabel = 'Registration closes 5 May 2026 at 23:59 WIB';

      tester.view.physicalSize = const Size(320 * 3, 568 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var bookmarkTaps = 0;
      await _pumpCard(
        tester,
        CompetitionCard(
          competition: _competition(
            title: longTitle,
            category: longCategory,
            format: CompetitionFormat.offline,
          ),
          isBookmarked: true,
          onBookmark: () => bookmarkTaps++,
          statusBadge: const StatusBadge(
            status: ParticipationStatus.registered,
          ),
          footer: const Text(
            'Update Status',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          dateLabel: longDateLabel,
        ),
      );
      await tester.pumpAndSettle();

      // Collected before the interaction below so a layout regression still
      // fails the test even if the tap itself succeeds.
      final initialException = tester.takeException();

      expect(find.byType(CompetitionCard), findsOneWidget);
      expect(tester.getSize(find.byType(CompetitionCard)).width, 288.0);
      expect(
        find.text(longTitle),
        findsNWidgets(2),
        reason: 'title row plus fallback poster',
      );
      expect(find.text(longCategory), findsOneWidget);
      expect(find.text('Registered'), findsOneWidget);
      expect(find.text(longDateLabel), findsOneWidget);
      expect(find.text('Update Status'), findsOneWidget);

      // The bookmark action is still reachable at this width.
      final bookmark = find.byTooltip('Remove bookmark');
      expect(bookmark, findsOneWidget);
      await tester.tap(bookmark);
      await tester.pumpAndSettle();
      expect(bookmarkTaps, 1);

      expect(
        initialException,
        isNull,
        reason: 'initial layout on a 320x568 screen must not overflow',
      );
      expect(
        tester.takeException(),
        isNull,
        reason: 'tapping the bookmark must not overflow',
      );
    });

    // NEW-01 regression guard: on real phone widths the category chip and the
    // status badge must render their full labels (no ellipsis) and the
    // bookmark must stay flush against the card's inner right edge.
    for (final (label, logicalSize, ratio) in <(String, Size, double)>[
      ('360x800', Size(360, 800), 3),
      ('412x915', Size(412, 915), 3),
    ]) {
      testWidgets('$label: category and badge render without ellipsis', (
        WidgetTester tester,
      ) async {
        tester.view.physicalSize = logicalSize * ratio;
        tester.view.devicePixelRatio = ratio;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await _pumpCard(
          tester,
          CompetitionCard(
            competition: _competition(category: 'UI/UX Design'),
            isBookmarked: true,
            onBookmark: () {},
            statusBadge: const StatusBadge(
              status: ParticipationStatus.registered,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester.takeException(),
          isNull,
          reason: '$label: the card must not overflow',
        );

        final category = tester.renderObject<RenderParagraph>(
          find.text('UI/UX Design'),
        );
        expect(
          category.didExceedMaxLines,
          isFalse,
          reason: '$label: the category label must not be ellipsized',
        );

        final badge = tester.renderObject<RenderParagraph>(
          find.text('Registered'),
        );
        expect(
          badge.didExceedMaxLines,
          isFalse,
          reason: '$label: the status badge label must not be ellipsized',
        );

        // The bookmark action stays flush against the card's inner right edge
        // (within the IconButton's own 1px ink inset).
        final cardInnerRight =
            tester.getRect(find.byType(CompetitionCard)).right - 12;
        final bookmarkRight = tester
            .getRect(find.byTooltip('Remove bookmark'))
            .right;
        expect(
          bookmarkRight,
          lessThanOrEqualTo(cardInnerRight),
          reason: '$label: the bookmark must not overflow the card',
        );
        expect(
          bookmarkRight,
          greaterThanOrEqualTo(cardInnerRight - 2.0),
          reason: '$label: the bookmark must stay flush-right',
        );
      });
    }
  });
}
