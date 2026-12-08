enum CalendarEventType {
  deadline,
  competitionStart,
  ongoing,
}

class CalendarEvent {
  final String id;
  final String title;
  final String category;
  final DateTime date;
  final CalendarEventType type;

  const CalendarEvent({
    required this.id,
    required this.title,
    required this.category,
    required this.date,
    required this.type,
  });

  String get typeLabel {
    switch (type) {
      case CalendarEventType.deadline:
        return 'Registration Deadline';
      case CalendarEventType.competitionStart:
        return 'Competition Starts';
      case CalendarEventType.ongoing:
        return 'Ongoing';
    }
  }
}