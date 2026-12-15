import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/l10n/app_locale_provider.dart';
import 'package:app/features/my_competitions/domain/competition_timeline_item.dart';
import 'package:app/features/my_competitions/presentation/utils/my_competitions_formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Important timeline section of the Competition Detail screen (spec §13).
///
/// Events are sorted by date at build time: completed events are marked green,
/// the first future event is highlighted as the active/next one, and undated
/// events are listed last. An empty timeline falls back to placeholder copy.
class CompetitionTimeline extends ConsumerWidget {
  const CompetitionTimeline({super.key, required this.timeline});

  /// Timeline entries as provided by the organizer; empty shows the
  /// placeholder copy.
  final List<CompetitionTimelineItem> timeline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(appLocaleProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.t(lang, 'cd.timeline_title'),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 12),
        if (timeline.isEmpty)
          Text(
            AppStrings.t(lang, 'cd.timeline_empty'),
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          )
        else
          ..._buildTimelineRows(),
      ],
    );
  }

  /// Sorted rows of the timeline; called only when [timeline] is non-empty.
  List<Widget> _buildTimelineRows() {
    // Ascending by date, undated events last. `List.sort` is not stable, so
    // the original index is kept as tie-breaker to preserve insertion order
    // for events that share the same date.
    final indexed = timeline.indexed.toList()
      ..sort((a, b) {
        final aDate = a.$2.date;
        final bDate = b.$2.date;
        if (aDate == null && bDate == null) return a.$1.compareTo(b.$1);
        if (aDate == null) return 1;
        if (bDate == null) return -1;
        final byDate = aDate.compareTo(bDate);
        return byDate != 0 ? byDate : a.$1.compareTo(b.$1);
      });
    final items = [for (final (_, item) in indexed) item];

    final now = DateTime.now();
    final activeIndex = items.indexWhere(
      (e) => e.date != null && e.date!.isAfter(now),
    );

    return [
      for (var i = 0; i < items.length; i++)
        _TimelineRow(
          item: items[i],
          isCompleted: items[i].date != null && !items[i].date!.isAfter(now),
          isActive: i == activeIndex,
          isLast: i == items.length - 1,
        ),
    ];
  }
}

/// Single timeline event: status dot on a connector rail plus the event
/// content.
class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.item,
    required this.isCompleted,
    required this.isActive,
    required this.isLast,
  });

  final CompetitionTimelineItem item;
  final bool isCompleted;
  final bool isActive;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final BoxDecoration dotDecoration;
    if (isCompleted) {
      dotDecoration = const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.success,
      );
    } else if (isActive) {
      dotDecoration = const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.primary,
      );
    } else {
      // Upcoming events render as a hollow ring until they become active.
      dotDecoration = BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.surface,
        border: Border.all(color: AppColors.borderStrong, width: 2),
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  margin: const EdgeInsets.only(top: 3),
                  decoration: dotDecoration,
                ),
                if (!isLast)
                  Expanded(child: Container(width: 2, color: AppColors.border)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formatCompetitionDateLong(item.date),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                  if (item.description != null &&
                      item.description!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      item.description!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
