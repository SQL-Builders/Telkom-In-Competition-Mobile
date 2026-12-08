/// A saved deadline reminder setting of one competition.
///
/// The record stores the user's choice on the Deadline Reminder screen:
/// whether the reminder is [enabled] and how many days before the competition
/// deadline it fires. It is keyed by [competitionId], so at most one record
/// exists per competition; the storage layer upserts on save.
class DeadlineReminder {
  /// Creates a deadline reminder.
  const DeadlineReminder({
    required this.competitionId,
    required this.enabled,
    required this.daysBefore,
    required this.savedAt,
  });

  /// Days-before-deadline options offered by the reminder screen: 1 day,
  /// 3 days or 1 week before the deadline.
  static const List<int> allowedDaysBefore = [1, 3, 7];

  /// Default `daysBefore` value: 3 days before the deadline.
  static const int defaultDaysBefore = 3;

  /// Identifier of the competition this reminder belongs to; the storage key.
  final String competitionId;

  /// Whether the reminder is currently switched on.
  final bool enabled;

  /// How many days before the deadline the reminder fires; one of
  /// [allowedDaysBefore].
  final int daysBefore;

  /// Wall-clock time the setting was last saved.
  final DateTime savedAt;

  /// Returns a copy with the fields that are mutable on the reminder screen
  /// replaced.
  ///
  /// [competitionId] is the identity key and is never changed.
  DeadlineReminder copyWith({
    bool? enabled,
    int? daysBefore,
    DateTime? savedAt,
  }) {
    return DeadlineReminder(
      competitionId: competitionId,
      enabled: enabled ?? this.enabled,
      daysBefore: daysBefore ?? this.daysBefore,
      savedAt: savedAt ?? this.savedAt,
    );
  }
}
