/// User notification preferences backed by PostgREST
/// `public.notification_preferences`.
class NotificationPreferences {
  const NotificationPreferences({
    required this.deadlineReminders,
    required this.relevantCompetitions,
    required this.competitionUpdates,
  });

  static const NotificationPreferences defaults = NotificationPreferences(
    deadlineReminders: true,
    relevantCompetitions: true,
    competitionUpdates: true,
  );

  final bool deadlineReminders;
  final bool relevantCompetitions;
  final bool competitionUpdates;

  factory NotificationPreferences.fromMap(Map<String, dynamic> map) {
    return NotificationPreferences(
      deadlineReminders: (map['deadline_reminders'] as bool?) ?? true,
      relevantCompetitions: (map['relevant_competitions'] as bool?) ?? true,
      competitionUpdates: (map['competition_updates'] as bool?) ?? true,
    );
  }

  Map<String, dynamic> toUpsertMap(String userId) {
    return {
      'user_id': userId,
      'deadline_reminders': deadlineReminders,
      'relevant_competitions': relevantCompetitions,
      'competition_updates': competitionUpdates,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  NotificationPreferences copyWith({
    bool? deadlineReminders,
    bool? relevantCompetitions,
    bool? competitionUpdates,
  }) {
    return NotificationPreferences(
      deadlineReminders: deadlineReminders ?? this.deadlineReminders,
      relevantCompetitions: relevantCompetitions ?? this.relevantCompetitions,
      competitionUpdates: competitionUpdates ?? this.competitionUpdates,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is NotificationPreferences &&
        other.deadlineReminders == deadlineReminders &&
        other.relevantCompetitions == relevantCompetitions &&
        other.competitionUpdates == competitionUpdates;
  }

  @override
  int get hashCode =>
      Object.hash(deadlineReminders, relevantCompetitions, competitionUpdates);
}
