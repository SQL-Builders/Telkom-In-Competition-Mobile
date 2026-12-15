import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/l10n/app_locale_provider.dart';
import 'package:app/core/services/auth_session_service.dart';
import 'package:app/features/explore/data/models/competition.dart' as explore;
import 'package:app/features/explore/presentation/controller/explore_controller.dart';
import 'package:app/features/my_competitions/domain/competition_participation.dart';
import 'package:app/features/my_competitions/domain/competition_submission.dart';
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
import 'package:app/features/my_competitions/presentation/widgets/competition_team_flow.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_timeline.dart';
import 'package:app/features/team_finder/domain/team_post.dart';
import 'package:app/features/team_finder/presentation/providers/team_finder_provider.dart';
import 'package:flutter/services.dart';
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
        final lang = ref.watch(appLocaleProvider);
        final mySubmission = ref
            .watch(
              mySubmissionForCompetitionProvider(participation.competitionId),
            )
            .valueOrNull;
        final teamData = ref.watch(teamFinderProvider).valueOrNull;
        final myTeam = teamData?.myTeamForCompetition(
          participation.competitionId,
        );
        final currentUserId = AuthSessionService.instance.currentUserId;
        final isTeamLeader =
            myTeam == null ||
            (currentUserId != null && myTeam.leaderId == currentUserId);
        final maxTeamMembers = _resolveMaxTeamMembers(
          exploreCompetition ??
              _findExploreCompetition(exploreState.competitions),
          participation,
        );

        final String? registerLabel;
        final Color? registerColor;
        final VoidCallback? onRegister;

        if (mySubmission == null) {
          if (myTeam == null) {
            registerLabel = registrationStatus == RegistrationStatus.open
                ? AppStrings.t(lang, 'detail.reg_open')
                : AppStrings.t(lang, 'detail.reg_closed');
            registerColor = null;
            onRegister = registrationStatus == RegistrationStatus.open
                ? () => _openTeamRegistrationSheet(
                    context,
                    participation,
                    maxTeamMembers: maxTeamMembers,
                  )
                : null;
          } else if (isTeamLeader) {
            registerLabel = lang == AppLanguage.id
                ? 'Submit Proposal'
                : 'Submit Proposal';
            registerColor = AppColors.primary;
            onRegister = registrationStatus == RegistrationStatus.open
                ? () => _openRegisterSheet(
                    context,
                    participation,
                    team: myTeam,
                    maxTeamMembers: maxTeamMembers,
                  )
                : null;
          } else {
            registerLabel = lang == AppLanguage.id
                ? 'Menunggu Ketua Submit'
                : 'Waiting Leader to Submit';
            registerColor = const Color(0xFF64748B);
            onRegister = null;
          }
        } else {
          switch (mySubmission.status) {
            case SubmissionStatus.pending:
              registerLabel = AppStrings.t(lang, 'detail.sub_pending');
              registerColor = const Color(0xFF64748B);
              onRegister = null;
            case SubmissionStatus.approved:
              registerLabel = AppStrings.t(lang, 'detail.sub_approved');
              registerColor = const Color(0xFF16A34A);
              onRegister = null;
            case SubmissionStatus.revision:
              registerLabel = isTeamLeader
                  ? AppStrings.t(lang, 'detail.sub_revision')
                  : (lang == AppLanguage.id
                        ? 'Menunggu Revisi Ketua'
                        : 'Waiting Leader Revision');
              registerColor = const Color(0xFFEA580C);
              onRegister = isTeamLeader
                  ? () => _openRegisterSheet(
                      context,
                      participation,
                      team: myTeam,
                      existingSubmission: mySubmission,
                      maxTeamMembers: maxTeamMembers,
                    )
                  : null;
            case SubmissionStatus.rejected:
              registerLabel = AppStrings.t(lang, 'detail.sub_rejected');
              registerColor = const Color(0xFF64748B);
              onRegister = null;
          }
        }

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
                        if (myTeam != null) ...[
                          MyCompetitionTeamCard(
                            team: myTeam,
                            isLeader: isTeamLeader,
                            onCopyCode: () {
                              Clipboard.setData(
                                ClipboardData(text: myTeam.inviteCode),
                              );
                              messenger.hideCurrentSnackBar();
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Invite code copied: ${myTeam.inviteCode}',
                                  ),
                                ),
                              );
                            },
                            onOpenRecruitment: () =>
                                _openPublishRecruitmentSheet(context, myTeam),
                            onViewIncoming: () =>
                                context.push('/team-finder?tab=incoming'),
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (mySubmission != null) ...[
                          _SubmissionStatusCard(
                            submission: mySubmission,
                            lang: lang,
                            onRevise:
                                (mySubmission.status ==
                                        SubmissionStatus.revision &&
                                    isTeamLeader)
                                ? () => _openRegisterSheet(
                                    context,
                                    participation,
                                    team: myTeam,
                                    existingSubmission: mySubmission,
                                    maxTeamMembers: maxTeamMembers,
                                  )
                                : null,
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
            manageLabel: isTracked
                ? AppStrings.t(lang, 'detail.manage_status')
                : AppStrings.t(lang, 'detail.track'),
            registerLabel: registerLabel,
            registerColor: registerColor,
            onRegister: onRegister,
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

  int _resolveMaxTeamMembers(
    explore.Competition? exploreCompetition,
    CompetitionParticipation participation,
  ) {
    if (exploreCompetition != null) return exploreCompetition.maxTeamMembers;
    final raw = participation.teamSize ?? '';
    final match = RegExp(r'\d+').firstMatch(raw);
    if (match != null) {
      final parsed = int.tryParse(match.group(0)!);
      if (parsed != null && parsed >= 1 && parsed <= 20) return parsed;
    }
    return 3;
  }

  Future<void> _openTeamRegistrationSheet(
    BuildContext context,
    CompetitionParticipation participation, {
    int maxTeamMembers = 3,
  }) async {
    final message = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => TeamRegistrationSheet(
        participation: participation,
        maxTeamMembers: maxTeamMembers,
      ),
    );

    if (message != null && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _openPublishRecruitmentSheet(
    BuildContext context,
    TeamPost team,
  ) async {
    final published = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => PublishRecruitmentSheet(team: team),
    );
    if (published == true && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Team published to Team Finder!'),
          ),
        );
    }
  }

  Future<void> _openRegisterSheet(
    BuildContext context,
    CompetitionParticipation participation, {
    TeamPost? team,
    CompetitionSubmission? existingSubmission,
    int maxTeamMembers = 3,
  }) async {
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _RegisterCompetitionSheet(
        participation: participation,
        team: team,
        existingSubmission: existingSubmission,
        maxTeamMembers: maxTeamMembers,
      ),
    );

    if (submitted == true && context.mounted) {
      final isRevision = existingSubmission != null;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              isRevision
                  ? 'Revision submitted! Waiting for admin review.'
                  : 'Registration submitted! Status updated to Registered.',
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

class _SubmissionStatusCard extends StatelessWidget {
  const _SubmissionStatusCard({
    required this.submission,
    required this.lang,
    this.onRevise,
  });

  final CompetitionSubmission submission;
  final AppLanguage lang;
  final VoidCallback? onRevise;

  @override
  Widget build(BuildContext context) {
    final (bgColor, borderColor, accentColor, icon, helperText) =
        switch (submission.status) {
          SubmissionStatus.pending => (
            const Color(0xFFFFFBEB),
            const Color(0xFFFDE68A),
            const Color(0xFFB45309),
            Icons.hourglass_top_rounded,
            AppStrings.t(lang, 'detail.waiting_review'),
          ),
          SubmissionStatus.approved => (
            const Color(0xFFF0FDF4),
            const Color(0xFFBBF7D0),
            const Color(0xFF15803D),
            Icons.verified_rounded,
            AppStrings.t(lang, 'detail.approved_desc'),
          ),
          SubmissionStatus.revision => (
            const Color(0xFFFFF7ED),
            const Color(0xFFFED7AA),
            const Color(0xFFC2410C),
            Icons.edit_note_rounded,
            AppStrings.t(lang, 'detail.revision_desc'),
          ),
          SubmissionStatus.rejected => (
            const Color(0xFFFEF2F2),
            const Color(0xFFFECACA),
            const Color(0xFFB91C1C),
            Icons.cancel_rounded,
            AppStrings.t(lang, 'detail.rejected_desc'),
          ),
        };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accentColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Submission: ${submission.status.label}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
                ),
              ),
              if (submission.score != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: borderColor),
                  ),
                  child: Text(
                    'Score: ${submission.score!.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: accentColor,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${submission.teamName} • ${submission.title}',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF20232B),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            helperText,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          if (submission.teamMembers.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Members: ${submission.teamMembers.join(', ')}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (submission.feedback.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: borderColor),
              ),
              child: Text(
                '${AppStrings.t(lang, 'detail.admin_note')}: ${submission.feedback.trim()}',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF20232B),
                  height: 1.4,
                ),
              ),
            ),
          ],
          if (onRevise != null) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onRevise,
                icon: const Icon(Icons.edit_rounded, size: 16),
                label: Text(
                  AppStrings.t(lang, 'detail.revise_btn'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: accentColor,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RegisterCompetitionSheet extends ConsumerStatefulWidget {
  const _RegisterCompetitionSheet({
    required this.participation,
    this.team,
    this.existingSubmission,
    this.maxTeamMembers = 3,
  });

  final CompetitionParticipation participation;
  final TeamPost? team;
  final CompetitionSubmission? existingSubmission;
  final int maxTeamMembers;

  @override
  ConsumerState<_RegisterCompetitionSheet> createState() =>
      _RegisterCompetitionSheetState();
}

class _RegisterCompetitionSheetState
    extends ConsumerState<_RegisterCompetitionSheet> {
  late final TextEditingController _teamController;
  late final TextEditingController _titleController;
  late final TextEditingController _linkController;
  final _extraLinkInputController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  late final List<String> _members;
  late final List<String> _extraLinks;
  String? _extraLinkError;
  late String _stage;
  bool _submitting = false;
  String? _submitError;

  bool get _isRevision => widget.existingSubmission != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingSubmission;
    final team = widget.team;
    _teamController = TextEditingController(
      text: existing?.teamName ?? team?.teamName ?? '',
    );
    _titleController = TextEditingController(text: existing?.title ?? '');
    _linkController = TextEditingController(text: existing?.proposalUrl ?? '');
    _extraLinks = List<String>.from(existing?.extraLinks ?? const []);
    final teamExtraMembers = team != null
        ? team.members
              .where((m) => !m.isLeader)
              .map((m) => m.memberName)
              .toList()
        : const <String>[];
    _members = List<String>.from(
      existing != null && existing.teamMembers.isNotEmpty
          ? existing.teamMembers
          : teamExtraMembers,
    );
    _stage = existing?.stage ?? 'Kampus Bandung';
  }

  @override
  void dispose() {
    _teamController.dispose();
    _titleController.dispose();
    _linkController.dispose();
    _extraLinkInputController.dispose();
    super.dispose();
  }

  void _addExtraLink() {
    final raw = _extraLinkInputController.text.trim();
    if (raw.isEmpty) return;
    if (_extraLinks.length >= 3) {
      setState(() => _extraLinkError = 'Maximum 3 additional links allowed.');
      return;
    }
    if (!raw.startsWith('https://') || raw.contains(RegExp(r'\s'))) {
      setState(
        () => _extraLinkError = 'Link must start with https:// (no spaces)',
      );
      return;
    }
    if (_extraLinks.contains(raw)) {
      setState(() => _extraLinkError = 'Link already added.');
      return;
    }
    setState(() {
      _extraLinks.add(raw);
      _extraLinkInputController.clear();
      _extraLinkError = null;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_extraLinkInputController.text.trim().isNotEmpty) {
      _addExtraLink();
      if (_extraLinkError != null) return;
    }
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    try {
      final notifier = ref.read(myCompetitionsControllerProvider.notifier);
      if (_isRevision) {
        await notifier.reviseSubmission(
          competitionId: widget.participation.competitionId,
          submissionId: widget.existingSubmission!.id,
          teamName: _teamController.text,
          title: _titleController.text,
          teamMembers: _members,
          proposalUrl: _linkController.text,
          extraLinks: _extraLinks,
          stage: _stage,
        );
      } else {
        await notifier.submitRegistration(
          participation: widget.participation,
          teamId: widget.team?.id,
          teamName: _teamController.text,
          title: _titleController.text,
          teamMembers: _members,
          proposalUrl: _linkController.text,
          extraLinks: _extraLinks,
          stage: _stage,
        );
      }
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitError = err.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(appLocaleProvider);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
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
                _isRevision
                    ? AppStrings.t(lang, 'detail.revise_title')
                    : AppStrings.t(lang, 'detail.register_title'),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.participation.title,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              if (_isRevision &&
                  widget.existingSubmission!.feedback.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFED7AA)),
                  ),
                  child: Text(
                    'Admin Revision Note: ${widget.existingSubmission!.feedback.trim()}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF9A3412),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              TextFormField(
                controller: _teamController,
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
                controller: _titleController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Proposal / Project Title',
                  hintText: 'e.g. Smart Campus Energy Monitor',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final trimmed = v?.trim() ?? '';
                  if (trimmed.isEmpty) return 'Proposal title is required';
                  if (trimmed.length > 200) return 'Max 200 characters';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _linkController,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Google Drive Proposal Link *',
                  hintText: 'https://drive.google.com/file/d/...',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final trimmed = v?.trim() ?? '';
                  if (trimmed.isEmpty) {
                    return 'Google Drive proposal link is required';
                  }
                  if (!trimmed.startsWith('https://') ||
                      trimmed.contains(RegExp(r'\s'))) {
                    return 'Link must start with https:// (no spaces)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _extraLinkInputController,
                      enabled: !_submitting && _extraLinks.length < 3,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _addExtraLink(),
                      decoration: InputDecoration(
                        labelText:
                            'Link Tambahan (opsional, ${_extraLinks.length}/3)',
                        hintText: 'https://github.com/... / figma / youtube',
                        errorText: _extraLinkError,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: FilledButton(
                      onPressed: (!_submitting && _extraLinks.length < 3)
                          ? _addExtraLink
                          : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('+ Link'),
                    ),
                  ),
                ],
              ),
              if (_extraLinks.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: List.generate(_extraLinks.length, (idx) {
                    return InputChip(
                      label: Text(
                        _extraLinks[idx],
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      onDeleted: _submitting
                          ? null
                          : () => setState(() {
                              _extraLinks.removeAt(idx);
                              _extraLinkError = null;
                            }),
                    );
                  }),
                ),
              ],
              const SizedBox(height: 12),
              Consumer(
                builder: (context, ref, _) {
                  final campuses = ref.watch(campusesProvider).valueOrNull ??
                      const [
                        'Kampus Bandung',
                        'Kampus Purwokerto',
                        'Kampus Jakarta',
                        'Kampus Surabaya',
                      ];
                  final options = campuses.contains(_stage)
                      ? campuses
                      : [...campuses, _stage];
                  final selectedValue = options.contains(_stage)
                      ? _stage
                      : options.first;
                  return DropdownButtonFormField<String>(
                    initialValue: selectedValue,
                    decoration: InputDecoration(
                      labelText: AppStrings.t(lang, 'detail.stage'),
                      border: const OutlineInputBorder(),
                    ),
                    items: [
                      for (final campus in options)
                        DropdownMenuItem(value: campus, child: Text(campus)),
                    ],
                    onChanged: _submitting
                        ? null
                        : (value) {
                            if (value != null) {
                              setState(() => _stage = value);
                            }
                          },
                  );
                },
              ),
              if (_submitError != null) ...[
                const SizedBox(height: 10),
                Text(
                  _submitError!,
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
                  onPressed: _submitting ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.textOnPrimary,
                  ),
                  child: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          _isRevision
                              ? AppStrings.t(lang, 'detail.submit_rev')
                              : AppStrings.t(lang, 'detail.submit_reg'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
