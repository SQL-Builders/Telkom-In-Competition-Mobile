import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/notifications/deadline_notification_service.dart';
import 'package:app/features/explore/data/models/competition.dart';
import 'package:app/features/explore/presentation/widgets/competition_card.dart';
// The MC domain reuses the name `CompetitionFormat` (individual/team); only the
// explore enum (online/hybrid/offline) is used by `_toCardCompetition`.
import 'package:app/features/my_competitions/domain/competition_participation.dart'
    hide CompetitionFormat;
import 'package:app/features/my_competitions/domain/deadline_reminder.dart';
import 'package:app/features/my_competitions/presentation/providers/deadline_reminder_providers.dart';
import 'package:app/features/my_competitions/presentation/providers/my_competitions_providers.dart';
import 'package:app/features/my_competitions/presentation/utils/my_competitions_formatters.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_error_state.dart';
import 'package:app/features/my_competitions/presentation/widgets/deadline_reminder_bottom_actions.dart';
import 'package:app/features/my_competitions/presentation/widgets/notification_permission_card.dart';
import 'package:app/features/my_competitions/presentation/widgets/reminder_timing_selector.dart';
import 'package:app/features/my_competitions/presentation/widgets/reminder_toggle_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Result of leaving the Deadline Reminder screen through Save.
///
/// Carries the persisted [reminder] plus whether the OS notification was
/// actually scheduled: an enabled reminder whose fire time is already in the
/// past is persisted but not scheduled.
class DeadlineReminderSaveResult {
  const DeadlineReminderSaveResult({
    required this.reminder,
    required this.notificationScheduled,
  });

  /// The reminder setting that was persisted.
  final DeadlineReminder reminder;

  /// Whether the OS notification was scheduled (`false` when the reminder is
  /// disabled, when no deadline is known, or when the fire time is past).
  final bool notificationScheduled;
}

/// Full-screen "Deadline Reminder" flow for one competition participation.
///
/// Resolves its participation from the controller by id (same approach as
/// Competition Detail), so an unknown id falls back to a defensive "not found"
/// state. The reminder setting lives in `deadlineReminderControllerProvider`;
/// the screen derives the shown values from that provider on every build and
/// only overrides them locally while the user edits, so reopening the screen
/// for the same competition always reflects the saved setting. Saving persists
/// the setting, schedules or cancels the OS notification, and pops with a
/// [DeadlineReminderSaveResult] so Competition Detail can confirm with a
/// snackbar.
class DeadlineReminderScreen extends ConsumerStatefulWidget {
  const DeadlineReminderScreen({super.key, required this.competitionId});

  /// Identifier of the competition whose reminder is being configured.
  final String competitionId;

  @override
  ConsumerState<DeadlineReminderScreen> createState() =>
      _DeadlineReminderScreenState();
}

class _DeadlineReminderScreenState
    extends ConsumerState<DeadlineReminderScreen> {
  /// Local switch override; `null` while it follows the saved reminder.
  bool? _localEnabled;

  /// Local timing override; `null` while it follows the saved reminder.
  int? _localDays;

  /// Whether a save is in flight; blocks back navigation and the controls.
  bool _saving = false;

  /// Whether a permission request is in flight.
  bool _requestingPermission = false;

  /// Latest known OS notification permission state; `null` while it is being
  /// read.
  NotificationPermissionState? _permission;

  @override
  void initState() {
    super.initState();
    _loadPermissionState();
  }

  /// Reads the current permission state without triggering any OS prompt.
  ///
  /// A failing notification layer falls back to
  /// [NotificationPermissionState.notDetermined] so the card never stays on
  /// its loading state forever.
  Future<void> _loadPermissionState() async {
    NotificationPermissionState permission;
    try {
      permission = await ref
          .read(deadlineNotificationServiceProvider)
          .getPermissionState();
    } catch (_) {
      // The notification layer is unavailable; report the state as not
      // determined.
      permission = NotificationPermissionState.notDetermined;
    }
    if (!mounted) {
      return;
    }
    setState(() => _permission = permission);
  }

  /// Effective switch value: the local override, else the saved reminder, else
  /// OFF when nothing has been saved for this competition yet.
  bool _effectiveEnabled(DeadlineReminder? saved) {
    return _localEnabled ?? saved?.enabled ?? false;
  }

  /// Effective timing: the local override, else the saved value when it is
  /// still one of [DeadlineReminder.allowedDaysBefore], else the default.
  int _effectiveDaysBefore(DeadlineReminder? saved) {
    final localDays = _localDays;
    if (localDays != null) {
      return localDays;
    }
    if (saved != null &&
        DeadlineReminder.allowedDaysBefore.contains(saved.daysBefore)) {
      return saved.daysBefore;
    }
    return DeadlineReminder.defaultDaysBefore;
  }

  @override
  Widget build(BuildContext context) {
    final asyncParticipations = ref.watch(myCompetitionsControllerProvider);

    return asyncParticipations.when(
      loading: () => Scaffold(
        backgroundColor: AppColors.background,
        body: const SafeArea(
          child: Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
        ),
      ),
      error: (error, stackTrace) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          centerTitle: true,
          leading: const BackButton(),
          title: const Text('Deadline Reminder'),
        ),
        body: SafeArea(
          child: CompetitionErrorState(
            onRetry: () =>
                ref.read(myCompetitionsControllerProvider.notifier).refresh(),
          ),
        ),
      ),
      data: (participations) {
        final participation = _findParticipation(participations);

        if (participation == null) {
          return const _NotFoundScaffold();
        }

        // deadlineReminderControllerProvider is deliberately NOT autoDispose,
        // so its family state outlives this screen; deriving the shown values
        // from the watched provider on every build (instead of hydrating them
        // once in initState) stays correct when the screen is reopened.
        //
        // The reminder fetch can still be in flight after the participations
        // are loaded: rendering the default OFF state during that window would
        // let a toggle + Save silently overwrite (or cancel) an already-saved
        // reminder, so the editor is gated until the reminder state resolves.
        final asyncReminder = ref.watch(
          deadlineReminderControllerProvider(widget.competitionId),
        );
        if (asyncReminder.isLoading && !asyncReminder.hasValue) {
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(
              backgroundColor: AppColors.surface,
              centerTitle: true,
              leading: const BackButton(),
              title: const Text('Deadline Reminder'),
            ),
            body: const SafeArea(
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            ),
          );
        }
        final saved = asyncReminder.valueOrNull;
        final enabled = _effectiveEnabled(saved);
        final daysBefore = _effectiveDaysBefore(saved);

        return PopScope(
          // Block system back while a save is in flight; the flow must finish
          // and pop with the persisted result itself.
          canPop: !_saving,
          child: Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(
              backgroundColor: AppColors.surface,
              centerTitle: true,
              leading: const BackButton(),
              title: const Text('Deadline Reminder'),
            ),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CompetitionCard(
                      competition: _toCardCompetition(participation),
                      dateLabel: formatCompetitionDate(
                        participation.registrationDeadline,
                      ),
                      showFormatMeta: false,
                      showPosterYear: _hasKnownDate(participation),
                    ),
                    const SizedBox(height: 16),
                    ReminderToggleCard(
                      value: enabled,
                      onChanged: _saving
                          ? null
                          : (value) => setState(() => _localEnabled = value),
                    ),
                    const SizedBox(height: 12),
                    ReminderTimingSelector(
                      selectedDays: daysBefore,
                      onChanged: _saving
                          ? null
                          : (days) => setState(() => _localDays = days),
                    ),
                    const SizedBox(height: 12),
                    NotificationPermissionCard(
                      state: _permission,
                      busy: _requestingPermission,
                      onRequestPermission: _requestPermission,
                    ),
                  ],
                ),
              ),
            ),
            bottomNavigationBar: DeadlineReminderBottomActions(
              saving: _saving,
              onSave: _save,
            ),
          ),
        );
      },
    );
  }

  /// Returns the first participation whose competition id matches
  /// [DeadlineReminderScreen.competitionId], or `null` when none is loaded.
  CompetitionParticipation? _findParticipation(
    List<CompetitionParticipation> participations,
  ) {
    for (final participation in participations) {
      if (participation.competitionId == widget.competitionId) {
        return participation;
      }
    }
    return null;
  }

  /// Prompts the user for notification permission and reports the outcome.
  ///
  /// The card keeps showing the previous state while the OS prompt is open; a
  /// non-granted outcome is confirmed with a snackbar.
  Future<void> _requestPermission() async {
    if (_requestingPermission) {
      return; // re-entry guard; the button is disabled as well
    }
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _requestingPermission = true);
    NotificationPermissionState result;
    try {
      result = await ref
          .read(deadlineNotificationServiceProvider)
          .requestPermission();
    } catch (_) {
      // The notification layer is unavailable; report the outcome as not
      // determined so the busy state always resets and the outcome is still
      // confirmed with a snackbar.
      result = NotificationPermissionState.notDetermined;
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _permission = result;
      _requestingPermission = false;
    });
    if (result != NotificationPermissionState.granted) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Notifications are still disabled.')),
      );
    }
  }

  /// Persists the reminder, schedules or cancels its OS notification, then pops
  /// with a [DeadlineReminderSaveResult] so Competition Detail can confirm with
  /// a snackbar; on failure the screen stays open so the user can retry.
  Future<void> _save() async {
    if (_saving) {
      return; // re-entry guard; the Save button is disabled as well
    }
    final participation = _findParticipation(
      ref.read(myCompetitionsControllerProvider).valueOrNull ??
          const <CompetitionParticipation>[],
    );
    if (participation == null) {
      return; // defensive: the "not found" state has no save action
    }
    final savedConfig = ref
        .read(deadlineReminderControllerProvider(widget.competitionId))
        .valueOrNull;
    final enabled = _effectiveEnabled(savedConfig);
    final daysBefore = _effectiveDaysBefore(savedConfig);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      final savedReminder = await ref
          .read(
            deadlineReminderControllerProvider(widget.competitionId).notifier,
          )
          .save(enabled: enabled, daysBefore: daysBefore);
      var notificationScheduled = false;
      try {
        if (savedReminder.enabled) {
          // A null registration deadline skips scheduling; the configuration
          // is still saved.
          final deadline = participation.registrationDeadline;
          if (deadline != null) {
            notificationScheduled = await ref
                .read(deadlineNotificationServiceProvider)
                .scheduleReminder(
                  competitionId: widget.competitionId,
                  competitionTitle: participation.title,
                  deadline: deadline,
                  daysBefore: savedReminder.daysBefore,
                );
          }
        } else {
          await ref
              .read(deadlineNotificationServiceProvider)
              .cancelReminder(widget.competitionId);
        }
      } catch (_) {
        // The notification layer is unavailable; the configuration is still
        // saved.
      }
      if (!mounted) {
        return;
      }
      context.pop(
        DeadlineReminderSaveResult(
          reminder: savedReminder,
          notificationScheduled: notificationScheduled,
        ),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _saving = false);
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not save the reminder.')),
      );
    }
  }
}

/// Defensive state for ids that are not part of the loaded participations.
///
/// Mirrors the Competition Detail "not found" state so an unexpected deep link
/// never crashes the screen.
class _NotFoundScaffold extends StatelessWidget {
  const _NotFoundScaffold();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        centerTitle: true,
        leading: const BackButton(),
        title: const Text('Deadline Reminder'),
      ),
      body: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.emoji_events_outlined, size: 48, color: AppColors.muted),
            SizedBox(height: 12),
            Text(
              'Competition not found.',
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// Whether [participation] has any real date to derive a year from.
///
/// The shared card's poster falls back to a synthetic `2000` deadline when the
/// participation carries no date at all; in that case the poster year must be
/// hidden (`showPosterYear: false`) instead of showing the placeholder year.
bool _hasKnownDate(CompetitionParticipation participation) {
  return participation.registrationDeadline != null ||
      participation.competitionDate != null ||
      participation.startDate != null ||
      participation.endDate != null;
}

/// Builds the explore [Competition] view-model rendered by the shared card.
///
/// Mirrors the My Competitions list mapper: the format meta item stays hidden
/// because `showFormatMeta` is `false`, the registration deadline is shown via
/// the card's `dateLabel`, and the fallback chain below only satisfies the
/// non-null `deadline` contract of the card. When the participation has no
/// real date at all, the caller passes `showPosterYear: false` so the
/// synthetic `2000` fallback year is hidden from the poster.
Competition _toCardCompetition(CompetitionParticipation participation) {
  return Competition(
    id: participation.competitionId,
    title: participation.title,
    category: participation.category ?? '',
    description: participation.description ?? '',
    keywords: const <String>[],
    deadline:
        participation.registrationDeadline ??
        participation.competitionDate ??
        participation.startDate ??
        participation.endDate ??
        DateTime(2000, 1, 1),
    format: switch (participation.mode) {
      CompetitionMode.online => CompetitionFormat.online,
      CompetitionMode.offline => CompetitionFormat.offline,
      CompetitionMode.hybrid => CompetitionFormat.hybrid,
      null => CompetitionFormat.online,
    },
    posterUrl: participation.posterUrl,
  );
}
