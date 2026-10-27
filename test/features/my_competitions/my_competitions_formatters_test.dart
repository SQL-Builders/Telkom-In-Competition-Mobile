/// Unit tests for the pure formatters used by the My Competitions screen.
///
/// The app deliberately does not ship `intl`, so `formatCompetitionDate` uses a
/// hand-rolled month-abbreviation table; these tests pin its exact output.
library;

import 'package:app/features/my_competitions/presentation/utils/my_competitions_formatters.dart';
import 'package:flutter_test/flutter_test.dart';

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
