import 'package:app/features/my_competitions/domain/competition_participation.dart';
import 'package:flutter/material.dart';

/// Scrollable status filter chips with a per-status count (PRD §7.4).
///
/// Selecting a chip only filters the list in place; it never navigates.
class StatusFilterTabs extends StatelessWidget {
  const StatusFilterTabs({
    super.key,
    required this.selectedStatus,
    required this.counts,
    required this.onStatusSelected,
  });

  /// Status whose chip is currently highlighted.
  final ParticipationStatus selectedStatus;

  /// Number of participations per status, rendered inside each chip label.
  final Map<ParticipationStatus, int> counts;

  /// Called with the tapped status.
  final ValueChanged<ParticipationStatus> onStatusSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (final status in ParticipationStatus.values) ...[
            if (status != ParticipationStatus.values.first)
              const SizedBox(width: 8),
            ChoiceChip(
              showCheckmark: false,
              selected: status == selectedStatus,
              label: Text('${status.label} (${counts[status] ?? 0})'),
              onSelected: (_) => onStatusSelected(status),
            ),
          ],
        ],
      ),
    );
  }
}
