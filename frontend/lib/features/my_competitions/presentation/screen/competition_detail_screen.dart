import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/services/auth_session_service.dart';
import 'package:app/features/explore/data/models/competition.dart' as explore;
import 'package:app/features/explore/presentation/controller/explore_controller.dart';
import 'package:app/features/my_competitions/domain/competition_participation.dart';
import 'package:app/features/my_competitions/presentation/providers/my_competitions_providers.dart';
import 'package:app/features/my_competitions/presentation/screen/deadline_reminder_screen.dart';
import 'package:app/features/my_competitions/presentation/widgets/about_competition_section.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_bottom_actions.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_date_rows.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_detail_header.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_details_grid.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_error_state.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_metadata_chips.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_organizer_section.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_timeline.dart';
import 'package:app/features/my_competitions/presentation/widgets/deadline_reminder_card.dart';
import 'package:app/features/my_competitions/presentation/widgets/eligibility_section.dart';
import 'package:app/features/my_competitions/presentation/widgets/find_your_team_section.dart';
import 'package:app/features/my_competitions/presentation/widgets/organizer_card.dart';
import 'package:app/features/my_competitions/presentation/widgets/prize_pool_card.dart';
import 'package:app/features/my_competitions/presentation/widgets/registration_deadline_section.dart';
import 'package:app/features/my_competitions/presentation/widgets/registration_information_section.dart';
import 'package:app/features/my_competitions/presentation/widgets/saved_competitions_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Full-screen Competition Detail view for one participation
/// (spec §4-§19 of the detail v2 spec).
///
/// Pushed above the shell so the bottom action area is not covered by the
/// bottom navigation (spec §13). The screen resolves its participation from
/// the controller by id, so bookmark and status changes refresh the UI
/// automatically. An unknown id falls back to a defensive "not found" state.
///
/// Compact v3 rhythm: every inter-section gap is 16, with a thin 1px section
/// divider above About the competition, Eligibility & requirements, Important
/// timeline, Find Your Team, Deadline reminder, View Saved Competitions, and
/// Registration information (no divider above the Organizer card).
class CompetitionDetailScreen extends ConsumerWidget {
  const CompetitionDetailScreen({super.key, required this.competitionId});

  /// Identifier of the competition to display.
  final String competitionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
        body: SafeArea(
          child: CompetitionErrorState(
            onRetry: () =>
                ref.read(myCompetitionsControllerProvider.notifier).refresh(),
          ),
        ),
      ),
      data: (participations) {
        final trackedParticipation = _findParticipation(participations);
        final exploreState = ref.watch(exploreControllerProvider);
        final exploreCompetition = trackedParticipation == null
            ? _findExploreCompetition(exploreState.competitions)
            : null;
        final isTracked = trackedParticipation != null;
        final participation = trackedParticipation ??
            (exploreCompetition != null
                ? _participationFromExplore(
                    exploreCompetition,
                    isBookmarked: exploreState.bookmarkedIds.contains(
                      exploreCompetition.id,
                    ),
                  )
                : null);

        if (participation == null) {
          return const _NotFoundScaffold();
        }

        final description = participation.description;
        final theme = participation.theme;
        final hasAbout =
            (description != null && description.isNotEmpty) ||
            (theme != null && theme.isNotEmpty) ||
            participation.objectives.isNotEmpty ||
            participation.fields.isNotEmpty ||
            participation.deliverables.isNotEmpty;
        final messenger = ScaffoldMessenger.of(context);
        final registrationStatus = participation.registrationStatusAt(
          DateTime.now(),
        );

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CompetitionDetailHeader(
                    title: participation.title,
                    category: participation.category,
                    year: participation.year,
                    isBookmarked: participation.isBookmarked,
                    onBack: () => context.canPop()
                        ? context.pop()
                        : context.go('/my-competitions'),
                    onBookmarkToggle: () async {
                      if (!isTracked) {
                        ref
                            .read(exploreControllerProvider.notifier)
                            .toggleBookmark(participation.competitionId);
                        return;
                      }
                      try {
                        await ref
                            .read(myCompetitionsControllerProvider.notifier)
                            .toggleBookmark(participation.id);
                      } catch (_) {
                        // PROVISIONAL: copy reused from the card bookmark flow.
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Could not update bookmark. Please try again.',
                            ),
                          ),
                        );
                      }
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (description != null && description.isNotEmpty) ...[
                          Text(
                            description,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        CompetitionMetadataChips(
                          category: participation.category,
                          level: participation.level,
                          registrationStatus: registrationStatus,
                          personalStatus: participation.status,
                        ),
                        const SizedBox(height: 16),
                        CompetitionOrganizerSection(
                          title: participation.title,
                          organizer: participation.organizer,
                        ),
                        const SizedBox(height: 16),
                        CompetitionDetailsGrid(
                          mode: participation.mode,
                          format: participation.format,
                          teamSize: participation.teamSize,
                        ),
                        const SizedBox(height: 16),
                        PrizePoolCard(
                          prizePool: participation.prizePool,
                          prizeDescription: participation.prizeDescription,
                        ),
                        const SizedBox(height: 16),
                        RegistrationDeadlineSection(
                          deadline: participation.registrationDeadline,
                        ),
                        const SizedBox(height: 16),
                        CompetitionDateRows(
                          finalSubmissionDate:
                              participation.finalSubmissionDate,
                          competitionDate: participation.competitionDate,
                        ),
                        const SizedBox(height: 16),
                        if (hasAbout) ...[
                          const _SectionDivider(),
                          const SizedBox(height: 16),
                          AboutCompetitionSection(
                            description: description,
                            theme: theme,
                            objectives: participation.objectives,
                            fields: participation.fields,
                            deliverables: participation.deliverables,
                          ),
                          const SizedBox(height: 16),
                        ],
                        const _SectionDivider(),
                        const SizedBox(height: 16),
                        EligibilitySection(
                          eligibility: participation.eligibility,
                        ),
                        const SizedBox(height: 16),
                        const _SectionDivider(),
                        const SizedBox(height: 16),
                        CompetitionTimeline(timeline: participation.timeline),
                        const SizedBox(height: 16),
                        const _SectionDivider(),
                        const SizedBox(height: 16),
                        FindYourTeamSection(
                          teams: participation.teamPreviews,
                          onActionTap: () {
                            final router = GoRouter.maybeOf(context);
                            if (router != null) {
                              context.push(
                                '/team-finder?q=${Uri.encodeComponent(participation.title)}',
                              );
                            } else {
                              messenger.showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Find Your Team is not available yet.',
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                        const SizedBox(height: 16),
                        const _SectionDivider(),
                        const SizedBox(height: 16),
                        DeadlineReminderCard(
                          onTap: () async {
                            if (!isTracked) {
                              await ref
                                  .read(
                                    myCompetitionsControllerProvider.notifier,
                                  )
                                  .addParticipation(participation);
                            }
                            if (!context.mounted) return;
                            final result = await context
                                .push<DeadlineReminderSaveResult>(
                                  '/my-competitions/${Uri.encodeComponent(participation.competitionId)}/deadline-reminder',
                                );
                            if (result == null) {
                              return;
                            }
                            messenger.hideCurrentSnackBar();
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  !result.reminder.enabled
                                      ? 'Reminder turned off.'
                                      : result.notificationScheduled
                                      ? 'Reminder saved.'
                                      : 'Reminder saved, but no notification was scheduled.',
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                        const _SectionDivider(),
                        const SizedBox(height: 16),
                        SavedCompetitionsButton(
                          onTap: () => context.push('/bookmarks'),
                        ),
                        const SizedBox(height: 16),
                        OrganizerCard(
                          organizerName: participation.organizer,
                          organizerLogoUrl: participation.organizerLogoUrl,
                          organizerDescription:
                              participation.organizerDescription,
                        ),
                        const SizedBox(height: 16),
                        const _SectionDivider(),
                        const SizedBox(height: 16),
                        RegistrationInformationSection(
                          registrationFee: participation.registrationFee,
                          registrationMethod: participation.registrationMethod,
                          registrationUrl: participation.registrationUrl,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: CompetitionBottomActions(
            registrationStatus: registrationStatus,
            manageLabel: isTracked ? 'Manage Status' : 'Track Competition',
            onRegister: registrationStatus == RegistrationStatus.open
                ? () => _openRegisterSheet(context, ref, participation)
                : null,
            onManageStatus: () async {
              if (!isTracked) {
                await ref
                    .read(myCompetitionsControllerProvider.notifier)
                    .addParticipation(participation);
                messenger.hideCurrentSnackBar();
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Added to My Competitions as Planned.'),
                  ),
                );
                return;
              }
              final updatedStatus = await context.push<ParticipationStatus>(
                '/my-competitions/${Uri.encodeComponent(participation.competitionId)}/update-status',
                extra: participation,
              );
              if (updatedStatus == null) {
                return;
              }
              messenger.hideCurrentSnackBar();
              messenger.showSnackBar(
                SnackBar(
                  content: Text('Status updated to ${updatedStatus.label}.'),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _openRegisterSheet(
    BuildContext context,
    WidgetRef ref,
    CompetitionParticipation participation,
  ) async {
    final teamController = TextEditingController();
    final titleController = TextEditingController();
    final linkController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    String stage = 'University';
    bool submitting = false;
    String? submitError;

    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.border,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Register for Competition',
                        style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        participation.title,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: teamController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Team / Participant Name',
                          hintText: 'e.g. Tim Garuda Telkom',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) {
                          final trimmed = v?.trim() ?? '';
                          if (trimmed.isEmpty) return 'Team name is required';
                          if (trimmed.length > 120) return 'Max 120 characters';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: titleController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Proposal / Project Title',
                          hintText: 'e.g. Smart Campus Energy Monitor',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) {
                          final trimmed = v?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'Proposal title is required';
                          }
                          if (trimmed.length > 200) return 'Max 200 characters';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: linkController,
                        keyboardType: TextInputType.url,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(
                          labelText: 'Proposal / Pitch Deck Link (optional)',
                          hintText: 'https://drive.google.com/...',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) {
                          final trimmed = v?.trim() ?? '';
                          if (trimmed.isEmpty) return null;
                          if (!trimmed.startsWith('https://') ||
                              trimmed.contains(RegExp(r'\s'))) {
                            return 'Link must start with https:// (no spaces)';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: stage,
                        decoration: const InputDecoration(
                          labelText: 'Selection Stage',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'University',
                            child: Text('University Stage'),
                          ),
                          DropdownMenuItem(
                            value: 'National',
                            child: Text('National Stage'),
                          ),
                        ],
                        onChanged: submitting
                            ? null
                            : (value) {
                                if (value != null) {
                                  setModalState(() => stage = value);
                                }
                              },
                      ),
                      if (submitError != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          submitError!,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton(
                          onPressed: submitting
                              ? null
                              : () async {
                                  if (!formKey.currentState!.validate()) return;
                                  setModalState(() {
                                    submitting = true;
                                    submitError = null;
                                  });
                                  try {
                                    await ref
                                        .read(
                                          myCompetitionsControllerProvider
                                              .notifier,
                                        )
                                        .submitRegistration(
                                          participation: participation,
                                          teamName: teamController.text,
                                          title: titleController.text,
                                          proposalUrl: linkController.text,
                                          stage: stage,
                                        );
                                    if (sheetContext.mounted) {
                                      Navigator.pop(sheetContext, true);
                                    }
                                  } catch (err) {
                                    setModalState(() {
                                      submitting = false;
                                      submitError = err
                                          .toString()
                                          .replaceFirst('Exception: ', '');
                                    });
                                  }
                                },
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.textOnPrimary,
                          ),
                          child: submitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Submit Registration',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    teamController.dispose();
    titleController.dispose();
    linkController.dispose();

    if (submitted == true && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Registration submitted! Status updated to Registered.',
            ),
          ),
        );
    }
  }

  /// Returns the first participation whose competition id matches
  /// [competitionId], or `null` when none is loaded.
  CompetitionParticipation? _findParticipation(
    List<CompetitionParticipation> participations,
  ) {
    for (final participation in participations) {
      if (participation.competitionId == competitionId) {
        return participation;
      }
    }
    return null;
  }

  explore.Competition? _findExploreCompetition(
    List<explore.Competition> competitions,
  ) {
    for (final competition in competitions) {
      if (competition.id == competitionId) {
        return competition;
      }
    }
    return null;
  }

  CompetitionParticipation _participationFromExplore(
    explore.Competition competition, {
    required bool isBookmarked,
  }) {
    final mode = switch (competition.format) {
      explore.CompetitionFormat.online => CompetitionMode.online,
      explore.CompetitionFormat.offline => CompetitionMode.offline,
      explore.CompetitionFormat.hybrid => CompetitionMode.hybrid,
    };
    return CompetitionParticipation(
      id: 'participation-${competition.id}',
      userId: AuthSessionService.instance.currentUserId ?? 'local-user',
      competitionId: competition.id,
      title: competition.title,
      posterUrl: competition.posterUrl ?? '',
      startDate: competition.deadline,
      endDate: competition.deadline.add(const Duration(days: 14)),
      status: ParticipationStatus.planned,
      isBookmarked: isBookmarked,
      category: competition.category,
      year: competition.deadline.year,
      description: competition.description,
      level: CompetitionLevel.national,
      organizer: 'Telkom University',
      mode: mode,
      format: CompetitionFormat.team,
      registrationDeadline: competition.deadline,
      fields: competition.keywords,
    );
  }
}

/// Defensive state for ids that are not part of the loaded participations.
///
/// Mirrors the Update Status "not found" state so an unexpected deep link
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
        title: const Text('Competition Detail'),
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

/// Thin 1px divider between detail sections (compact v3 rhythm).
class _SectionDivider extends StatelessWidget {
  const _SectionDivider();

  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, thickness: 1, color: AppColors.border);
}
