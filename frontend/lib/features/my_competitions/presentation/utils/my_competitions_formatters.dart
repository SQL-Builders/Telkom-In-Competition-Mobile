/// Pure formatting helpers for the My Competitions presentation layer.
library;

/// English month abbreviations used by the date formatters below.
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

/// English full month names used by the long date formatter below.
///
/// Hand-rolled because the app does not ship the `intl` package.
const List<String> _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// Formats [date] as a short human-readable date, e.g. `5 Nov 2026`.
///
/// Returns the `Date TBD` placeholder when [date] is `null` (placeholder copy
/// per PRD §9.6).
String formatCompetitionDate(DateTime? date) {
  if (date == null) {
    return 'Date TBD';
  }
  final month = _monthAbbreviations[date.month - 1];
  return '${date.day} $month ${date.year}';
}

/// Formats [date] as a long human-readable date, e.g. `1 March 2026`.
///
/// Returns the `Date TBD` placeholder when [date] is `null` (placeholder copy
/// per PRD §9.6).
String formatCompetitionDateLong(DateTime? date) {
  if (date == null) {
    return 'Date TBD';
  }
  final month = _monthNames[date.month - 1];
  return '${date.day} $month ${date.year}';
}

/// Formats the [start]–[end] competition execution dates for display.
///
/// PRD §9.6 execution-date display; a range is shown because PRD §12.1
/// provides both `startDate` and `endDate`:
/// - [start] is `null` → `Date TBD` (regardless of [end]);
/// - [end] is `null` or the same calendar day as [start] → single date via
///   [formatCompetitionDate];
/// - same month and year → `10 – 12 Nov 2026`;
/// - same year, different month → `10 Nov – 2 Dec 2026`;
/// - different years → `10 Nov 2026 – 2 Jan 2027`.
String formatCompetitionDateRange(DateTime? start, DateTime? end) {
  if (start == null) {
    return 'Date TBD';
  }
  if (end == null ||
      (end.year == start.year &&
          end.month == start.month &&
          end.day == start.day)) {
    return formatCompetitionDate(start);
  }
  final startMonth = _monthAbbreviations[start.month - 1];
  final endMonth = _monthAbbreviations[end.month - 1];
  if (start.year == end.year && start.month == end.month) {
    return '${start.day} – ${end.day} $startMonth ${start.year}';
  }
  if (start.year == end.year) {
    return '${start.day} $startMonth – ${end.day} $endMonth ${start.year}';
  }
  return '${start.day} $startMonth ${start.year} – '
      '${end.day} $endMonth ${end.year}';
}

/// Returns the "active competitions" summary label for [count].
///
/// Singular for 1, plural otherwise: `1 active competition` /
/// `3 active competitions`.
String activeCompetitionsLabel(int count) =>
    count == 1 ? '1 active competition' : '$count active competitions';

/// Formats the time remaining until [deadline] for the detail screen.
///
/// Copy contract: null -> 'No deadline provided'; past-or-equal [now] ->
/// 'Registration closed'; same calendar day -> 'Closes today'; next calendar
/// day -> '1 day left'; otherwise `'<n> days left'`. PROVISIONAL copy.
String formatTimeRemaining(DateTime? deadline, {required DateTime now}) {
  if (deadline == null) {
    return 'No deadline provided';
  }
  if (!deadline.isAfter(now)) {
    return 'Registration closed';
  }
  final today = DateTime(now.year, now.month, now.day);
  final deadlineDay = DateTime(deadline.year, deadline.month, deadline.day);
  final days = deadlineDay.difference(today).inDays;
  if (days <= 0) {
    return 'Closes today';
  }
  if (days == 1) {
    return '1 day left';
  }
  return '$days days left';
}
