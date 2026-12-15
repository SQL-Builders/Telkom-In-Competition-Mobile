enum CompetitionFormat { online, hybrid, offline }

enum DeadlineStatus { open, closingSoon, closed }

class Competition {
  const Competition({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.keywords,
    required this.deadline,
    required this.format,
    this.posterUrl,
    this.maxTeamMembers = 3,
  });

  final String id;
  final String title;
  final String category;
  final String description;
  final List<String> keywords;
  final DateTime deadline;
  final CompetitionFormat format;
  final String? posterUrl;
  final int maxTeamMembers;

  DeadlineStatus get deadlineStatus {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final deadlineDate = DateTime(deadline.year, deadline.month, deadline.day);
    final daysLeft = deadlineDate.difference(todayDate).inDays;

    if (daysLeft < 0) return DeadlineStatus.closed;
    if (daysLeft <= 7) return DeadlineStatus.closingSoon;
    return DeadlineStatus.open;
  }
}
