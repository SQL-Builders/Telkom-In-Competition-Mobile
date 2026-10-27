/// Pure formatting helpers for the My Competitions presentation layer.
library;

/// English month abbreviations used by [formatCompetitionDate].
///
/// Hand-rolled because the app does not ship the `intl` package.
const List<String> _monthAbbreviations = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Formats [date] as a short human-readable date, e.g. `5 Nov 2026`.
String formatCompetitionDate(DateTime date) {
  final month = _monthAbbreviations[date.month - 1];
  return '${date.day} $month ${date.year}';
}

/// Returns the "active competitions" summary label for [count].
///
/// Singular for 1, plural otherwise: `1 active competition` /
/// `3 active competitions`.
String activeCompetitionsLabel(int count) =>
    count == 1 ? '1 active competition' : '$count active competitions';
