import '../domain/deadline_reminder.dart';

/// Abstraction over the Deadline Reminder storage.
///
/// The presentation layer depends only on this interface. A repository/service
/// layer backed by dummy data stands in until the backend contract is
/// confirmed; the real implementation must keep the same per-competition
/// upsert semantics, so a competition owns at most one reminder setting.
abstract class DeadlineReminderRepository {
  /// Returns the saved reminder of [competitionId], or `null` when no reminder
  /// was saved for it yet.
  Future<DeadlineReminder?> fetchReminder(String competitionId);

  /// Saves [reminder] and returns the stored record.
  ///
  /// Upsert keyed by [DeadlineReminder.competitionId]: an existing setting for
  /// the same competition is replaced, so repeated saves can never create
  /// duplicates.
  Future<DeadlineReminder> saveReminder(DeadlineReminder reminder);
}
