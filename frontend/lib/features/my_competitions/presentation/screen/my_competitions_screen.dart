import 'package:app/core/l10n/app_locale_provider.dart';
import 'package:app/features/explore/data/models/competition.dart';
import 'package:app/features/explore/presentation/widgets/competition_card.dart';
// The MC domain reuses the name `CompetitionFormat` (individual/team); only
// the explore enum (online/hybrid/offline) is used by `_toCardCompetition`.
import 'package:app/features/my_competitions/domain/competition_participation.dart'
    hide CompetitionFormat;
import 'package:app/features/my_competitions/presentation/providers/my_competitions_providers.dart';
import 'package:app/features/my_competitions/presentation/utils/my_competitions_formatters.dart';
import 'package:app/features/my_competitions/presentation/widgets/active_competition_summary_card.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_empty_state.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_error_state.dart';
import 'package:app/features/my_competitions/presentation/widgets/status_badge.dart';
import 'package:app/features/my_competitions/presentation/widgets/status_filter_tabs.dart';
import 'package:app/shared/widgets/skeleton_shimmer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Branch root of the "My Competitions" tab: a status-filtered participation
/// list (PRD §6/§7, FR-01..FR-08).
class MyCompetitionsScreen extends ConsumerStatefulWidget {
  const MyCompetitionsScreen({super.key});

  @override
  ConsumerState<MyCompetitionsScreen> createState() =>
      _MyCompetitionsScreenState();
}

class _MyCompetitionsScreenState extends ConsumerState<MyCompetitionsScreen> {
  bool _isRefreshing = false;

  Future<void> _handleRefresh() async {
    setState(() => _isRefreshing = true);
    try {
      await Future.wait([
        ref.read(myCompetitionsControllerProvider.notifier).refresh(),
        Future<void>.delayed(const Duration(milliseconds: 350)),
      ]);
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(appLocaleProvider);
    final asyncParticipations = ref.watch(myCompetitionsControllerProvider);

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(AppStrings.t(lang, 'my_comp.title')),
      ),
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
                  child: RefreshIndicator(
                    onRefresh: _handleRefresh,
                    child: _isRefreshing
                        ? const CompetitionCardSkeletonList()
                        : filtered.isEmpty
                        ? LayoutBuilder(
                            builder: (context, constraints) =>
                                SingleChildScrollView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      minHeight: constraints.maxHeight,
                                    ),
                                    child: const CompetitionEmptyState(),
                                  ),
                                ),
                          )
                        : ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(16),
                          itemCount: filtered.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final participation = filtered[index];

                            return CompetitionCard(
                              competition: _toCardCompetition(participation),
                              isBookmarked: participation.isBookmarked,
                              onBookmark: () async {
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
                              onTap: () => context.push(
                                '/my-competitions/${Uri.encodeComponent(participation.competitionId)}',
                              ),
                              statusBadge: StatusBadge(
                                status: participation.status,
                              ),
                              footer: _updateStatusButton(() async {
                                final messenger = ScaffoldMessenger.of(context);
                                final updatedStatus = await context
                                    .push<ParticipationStatus>(
                                      '/my-competitions/${Uri.encodeComponent(participation.competitionId)}/update-status',
                                      extra: participation,
                                    );
                                if (updatedStatus == null) {
                                  return;
                                }
                                messenger.hideCurrentSnackBar();
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Status updated to ${updatedStatus.label}.',
                                    ),
                                  ),
                                );
                              }),
                              dateLabel: _dateLabelFor(participation),
                              showFormatMeta: participation.mode != null,
                              showPosterYear: _hasKnownDate(participation),
                            );
                          },
                        ),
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

/// Builds the explore [Competition] view-model rendered by the shared card.
///
/// The card's deadline meta item is never displayed because [_dateLabelFor]
/// always provides its own label; the fallback date below only satisfies the
/// non-null `deadline` contract. [Competition.format] stays invisible while
/// `showFormatMeta` is `false` (mode `null`). When the participation has no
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

/// Execution-date copy shown by the card, identical to the previous My
/// Competitions card: `5 Nov 2026`, `10 – 12 Nov 2026` and `Date TBD`.
String _dateLabelFor(CompetitionParticipation participation) {
  return formatCompetitionDateRange(
    participation.startDate,
    participation.endDate,
  );
}

/// Full-width "Update Status" action carried over from the previous My
/// Competitions card and rendered as the shared card's footer.
Widget _updateStatusButton(VoidCallback onPressed) {
  return SizedBox(
    width: double.infinity,
    child: OutlinedButton(
      onPressed: onPressed,
      child: const Text('Update Status'),
    ),
  );
}
