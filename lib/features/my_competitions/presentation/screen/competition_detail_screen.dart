import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/my_competitions/domain/competition_participation.dart';
import 'package:app/features/my_competitions/presentation/providers/my_competitions_providers.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_bottom_actions.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_detail_header.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_details_grid.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_error_state.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_metadata_chips.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_organizer_section.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_poster.dart';
import 'package:app/features/my_competitions/presentation/widgets/prize_pool_card.dart';
import 'package:app/features/my_competitions/presentation/widgets/registration_deadline_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Full-screen Competition Detail view for one participation (spec §4-§15).
///
/// Pushed above the shell so the bottom action area is not covered by the
/// bottom navigation (spec §13). The screen resolves its participation from
/// the controller by id, so bookmark and status changes refresh the UI
/// automatically. An unknown id falls back to a defensive "not found" state.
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
        final participation = _findParticipation(participations);

        if (participation == null) {
          return const _NotFoundScaffold();
        }

        final description = participation.description;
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
                      final messenger = ScaffoldMessenger.of(context);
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
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: CompetitionPoster(
                      posterUrl: participation.posterUrl,
                      width: double.infinity,
                      height: 160,
                      borderRadius: 18,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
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
                        const SizedBox(height: 20),
                        CompetitionOrganizerSection(
                          title: participation.title,
                          organizer: participation.organizer,
                        ),
                        const SizedBox(height: 20),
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
                        const SizedBox(height: 20),
                        RegistrationDeadlineSection(
                          deadline: participation.registrationDeadline,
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
            onManageStatus: () async {
              final messenger = ScaffoldMessenger.of(context);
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
