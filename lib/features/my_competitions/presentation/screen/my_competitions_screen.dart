import 'package:app/features/my_competitions/domain/competition_participation.dart';
import 'package:app/features/my_competitions/presentation/providers/my_competitions_providers.dart';
import 'package:app/features/my_competitions/presentation/widgets/active_competition_summary_card.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_card.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_empty_state.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_error_state.dart';
import 'package:app/features/my_competitions/presentation/widgets/status_filter_tabs.dart';
import 'package:app/features/my_competitions/presentation/widgets/update_status_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Branch root of the "My Competitions" tab: a status-filtered participation
/// list (PRD §6/§7, FR-01..FR-08).
class MyCompetitionsScreen extends ConsumerWidget {
  const MyCompetitionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncParticipations = ref.watch(myCompetitionsControllerProvider);

    return Scaffold(
      appBar: AppBar(centerTitle: true, title: const Text('My Competitions')),
      body: SafeArea(
        child: asyncParticipations.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => CompetitionErrorState(
            onRetry: () =>
                ref.read(myCompetitionsControllerProvider.notifier).refresh(),
          ),
          data: (participations) {
            final selected = ref.watch(selectedStatusTabProvider);
            final counts = {
              for (final status in ParticipationStatus.values)
                status: ref.watch(participationCountByStatusProvider(status)),
            };
            final filtered = participations
                .where((participation) => participation.status == selected)
                .toList(growable: false);

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: ActiveCompetitionSummaryCard(
                    activeCount: ref.watch(activeParticipationCountProvider),
                  ),
                ),
                const SizedBox(height: 16),
                StatusFilterTabs(
                  selectedStatus: selected,
                  counts: counts,
                  onStatusSelected: (status) =>
                      ref.read(selectedStatusTabProvider.notifier).state =
                          status,
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: filtered.isEmpty
                      ? const CompetitionEmptyState()
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: filtered.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final participation = filtered[index];

                            return CompetitionCard(
                              participation: participation,
                              onTap: () => context.push(
                                '/my-competitions/${Uri.encodeComponent(participation.competitionId)}',
                              ),
                              onToggleBookmark: () async {
                                final messenger = ScaffoldMessenger.of(context);
                                try {
                                  await ref
                                      .read(
                                        myCompetitionsControllerProvider
                                            .notifier,
                                      )
                                      .toggleBookmark(participation.id);
                                } catch (_) {
                                  // PROVISIONAL: copy not specified in the PRD
                                  messenger.showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Could not update bookmark. Please try again.',
                                      ),
                                    ),
                                  );
                                }
                              },
                              onUpdateStatus: () async {
                                final messenger = ScaffoldMessenger.of(context);
                                final controller = ref.read(
                                  myCompetitionsControllerProvider.notifier,
                                );
                                final newStatus = await showUpdateStatusSheet(
                                  context,
                                  currentStatus: participation.status,
                                );
                                if (newStatus == null ||
                                    newStatus == participation.status) {
                                  return;
                                }
                                try {
                                  await controller.updateStatus(
                                    participation.id,
                                    newStatus,
                                  );
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Status updated to ${newStatus.label}.',
                                      ),
                                    ),
                                  );
                                } catch (_) {
                                  // PROVISIONAL: copy not specified in the PRD
                                  messenger.showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Could not update status. Please try again.',
                                      ),
                                    ),
                                  );
                                }
                              },
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
