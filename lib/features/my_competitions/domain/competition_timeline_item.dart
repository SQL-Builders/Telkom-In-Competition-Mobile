/// A single dated event of a competition's "Important timeline".
///
/// Data comes from the competition record; the detail screen derives the
/// completed/active/upcoming styling from [date] at render time.
class CompetitionTimelineItem {
  /// Creates a timeline item.
  const CompetitionTimelineItem({
    required this.title,
    this.date,
    this.description,
  });

  /// Event title, e.g. 'Registration Closes'.
  final String title;

  /// Event date; `null` renders the 'Date TBD' placeholder.
  final DateTime? date;

  /// Optional supporting description.
  final String? description;
}
