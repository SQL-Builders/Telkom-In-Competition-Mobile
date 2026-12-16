/// Riverpod providers for the Deadline Reminder feature of My Competitions.
library;

import 'package:app/features/profile/presentation/providers/profile_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/deadline_reminder_repository.dart';
import '../../data/mock_deadline_reminder_repository.dart';
import '../../domain/deadline_reminder.dart';

/// Provides the [DeadlineReminderRepository] used by the feature.
///
/// Deliberately NOT autoDispose: the in-memory mock is stateful (saved
/// reminders) and must survive refreshes.
///
/// In-memory repository until wired to the PostgREST deadline_reminders endpoint.
/// the backend is ready.
final deadlineReminderRepositoryProvider = Provider<DeadlineReminderRepository>((ref) {
  ref.watch(authRevisionProvider);
  return MockDeadlineReminderRepository();
});

/// Loads and saves the deadline reminder of one competition.
///
/// The family key is the competition id, so every screen showing a different
/// competition keeps its own reminder state.
final deadlineReminderControllerProvider =
    AsyncNotifierProvider.family<
      DeadlineReminderController,
      DeadlineReminder?,
      String
    >(DeadlineReminderController.new);

/// Owns the saved reminder of the competition identified by the family [arg]
/// and exposes the save (upsert) mutation available on the reminder screen.
class DeadlineReminderController
    extends FamilyAsyncNotifier<DeadlineReminder?, String> {
  @override
  Future<DeadlineReminder?> build(String competitionId) {
    ref.watch(authRevisionProvider);
    return ref
        .watch(deadlineReminderRepositoryProvider)
        .fetchReminder(competitionId);
  }

  /// Saves the reminder preference of this controller's competition and
  /// publishes the saved record to the UI.
  ///
  /// The write is an upsert keyed by the competition id: saving again replaces
  /// the previous setting instead of creating a duplicate. The record's
  /// `savedAt` is stamped with the current time.
  ///
  /// Throws an [ArgumentError] when [daysBefore] is not one of
  /// [DeadlineReminder.allowedDaysBefore]; nothing is persisted in that case.
  Future<DeadlineReminder> save({
    required bool enabled,
    required int daysBefore,
  }) async {
    if (!DeadlineReminder.allowedDaysBefore.contains(daysBefore)) {
      throw ArgumentError.value(
        daysBefore,
        'daysBefore',
        'Must be one of ${DeadlineReminder.allowedDaysBefore}',
      );
    }
    final saved = await ref
        .read(deadlineReminderRepositoryProvider)
        .saveReminder(
          DeadlineReminder(
            competitionId: arg,
            enabled: enabled,
            daysBefore: daysBefore,
            savedAt: DateTime.now(),
          ),
        );
    state = AsyncData(saved);
    return saved;
  }
}
