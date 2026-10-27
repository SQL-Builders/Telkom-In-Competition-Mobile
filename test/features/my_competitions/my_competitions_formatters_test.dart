/// Unit tests for the pure formatters used by the My Competitions screen.
///
/// The app deliberately does not ship `intl`, so the date formatters use a
/// hand-rolled month-abbreviation table; these tests pin their exact output,
/// including the en dash (U+2013) of the execution-date range separator.
library;

import 'package:app/features/my_competitions/presentation/utils/my_competitions_formatters.dart';
import 'package:flutter_test/flutter_test.dart';

/// The en dash (U+2013) used between the two dates of a range.
///
/// Written as an escape sequence so the expectation cannot quietly drift into
/// a hyphen-minus or an em dash when the file is edited.
const String _enDash = '\u2013';

void main() {
  group('formatCompetitionDate', () {
    test('formats a single-digit-day November date in UTC', () {
      // Arrange
      final date = DateTime.utc(2026, 11, 5);

      // Act
      final formatted = formatCompetitionDate(date);

      // Assert
      expect(formatted, '5 Nov 2026');
    });

    test('does not zero-pad the day of the month', () {
      expect(formatCompetitionDate(DateTime.utc(2026, 1, 1)), '1 Jan 2026');
    });

    test('formats a two-digit day in December', () {
      expect(formatCompetitionDate(DateTime.utc(2026, 12, 24)), '24 Dec 2026');
    });

    test('formats the last day of the year', () {
      expect(formatCompetitionDate(DateTime.utc(2026, 12, 31)), '31 Dec 2026');
    });

    test('formats a leap day', () {
      expect(formatCompetitionDate(DateTime.utc(2028, 2, 29)), '29 Feb 2028');
    });

    test('ignores the time component of the DateTime', () {
      final morning = DateTime.utc(2026, 11, 5, 0, 0, 1);
      final night = DateTime.utc(2026, 11, 5, 23, 59, 59);

      expect(formatCompetitionDate(morning), '5 Nov 2026');
      expect(formatCompetitionDate(night), '5 Nov 2026');
    });

    test('uses the expected abbreviation for all twelve months', () {
      const expectedAbbreviations = <int, String>{
        1: 'Jan',
        2: 'Feb',
        3: 'Mar',
        4: 'Apr',
        5: 'May',
        6: 'Jun',
        7: 'Jul',
        8: 'Aug',
        9: 'Sep',
        10: 'Oct',
        11: 'Nov',
        12: 'Dec',
      };

      for (final entry in expectedAbbreviations.entries) {
        expect(
          formatCompetitionDate(DateTime.utc(2026, entry.key, 15)),
          '15 ${entry.value} 2026',
          reason: 'month ${entry.key} must be abbreviated as ${entry.value}',
        );
      }
    });

    test('returns the Date TBD placeholder when the date is null', () {
      expect(formatCompetitionDate(null), 'Date TBD');
    });
  });

  group('formatCompetitionDateRange', () {
    test('returns the Date TBD placeholder when the start date is null', () {
      expect(formatCompetitionDateRange(null, null), 'Date TBD');
      expect(
        formatCompetitionDateRange(null, DateTime.utc(2026, 11, 12)),
        'Date TBD',
        reason: 'a missing start date wins over a known end date',
      );
    });

    test('falls back to the single-date format when the end date is null', () {
      expect(
        formatCompetitionDateRange(DateTime.utc(2026, 11, 10), null),
        '10 Nov 2026',
      );
    });

    test('collapses a same-day range to a single date', () {
      expect(
        formatCompetitionDateRange(
          DateTime.utc(2026, 11, 10),
          DateTime.utc(2026, 11, 10),
        ),
        '10 Nov 2026',
      );
      expect(
        formatCompetitionDateRange(
          DateTime.utc(2026, 11, 10, 0, 0, 1),
          DateTime.utc(2026, 11, 10, 23, 59, 59),
        ),
        '10 Nov 2026',
        reason: 'same calendar day even when the times differ',
      );
    });

    test('formats a range inside one month as "10 - 12 Nov 2026"', () {
      expect(
        formatCompetitionDateRange(
          DateTime.utc(2026, 11, 10),
          DateTime.utc(2026, 11, 12),
        ),
        '10 $_enDash 12 Nov 2026',
      );
    });

    test('formats a range spanning two months as "10 Nov - 2 Dec 2026"', () {
      expect(
        formatCompetitionDateRange(
          DateTime.utc(2026, 11, 10),
          DateTime.utc(2026, 12, 2),
        ),
        '10 Nov $_enDash 2 Dec 2026',
      );
    });

    test(
      'formats a range spanning two years as "10 Nov 2026 - 2 Jan 2027"',
      () {
        expect(
          formatCompetitionDateRange(
            DateTime.utc(2026, 11, 10),
            DateTime.utc(2027, 1, 2),
          ),
          '10 Nov 2026 $_enDash 2 Jan 2027',
        );
      },
    );

    test('separates every range with an en dash (U+2013), never a hyphen', () {
      final formattedRanges = <String>[
        formatCompetitionDateRange(
          DateTime.utc(2026, 11, 10),
          DateTime.utc(2026, 11, 12),
        ),
        formatCompetitionDateRange(
          DateTime.utc(2026, 11, 10),
          DateTime.utc(2026, 12, 2),
        ),
        formatCompetitionDateRange(
          DateTime.utc(2026, 11, 10),
          DateTime.utc(2027, 1, 2),
        ),
      ];

      for (final range in formattedRanges) {
        expect(range, contains(' $_enDash '));
        expect(
          range,
          isNot(contains('-')),
          reason: 'a hyphen-minus must never be used as the range separator',
        );
        expect(
          range.codeUnitAt(range.indexOf(_enDash)),
          0x2013,
          reason: 'the separator must be the en dash code point U+2013',
        );
      }
    });
  });

  group('activeCompetitionsLabel', () {
    test('uses the plural form for zero', () {
      expect(activeCompetitionsLabel(0), '0 active competitions');
    });

    test('uses the singular form for exactly one', () {
      expect(activeCompetitionsLabel(1), '1 active competition');
    });

    test('uses the plural form for more than one', () {
      expect(activeCompetitionsLabel(2), '2 active competitions');
      expect(activeCompetitionsLabel(3), '3 active competitions');
      expect(activeCompetitionsLabel(4), '4 active competitions');
    });

    test('does not add thousands separators', () {
      expect(activeCompetitionsLabel(1234), '1234 active competitions');
    });
  });
}
