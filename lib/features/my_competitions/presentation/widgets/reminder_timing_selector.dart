import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/my_competitions/domain/deadline_reminder.dart';
import 'package:flutter/material.dart';

/// Card with the days-before-deadline options of the reminder.
class ReminderTimingSelector extends StatelessWidget {
  const ReminderTimingSelector({
    super.key,
    required this.selectedDays,
    this.onChanged,
  });

  /// Human-readable labels of [DeadlineReminder.allowedDaysBefore].
  static const Map<int, String> _dayLabels = <int, String>{
    1: '1 day',
    3: '3 days',
    7: '1 week',
  };

  /// Currently selected number of days before the deadline.
  final int selectedDays;

  /// Called with the newly selected option; `null` disables the selector while
  /// a save is in flight.
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Reminder timing',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 12),
            SegmentedButton<int>(
              showSelectedIcon: false,
              // Stretches the segments across the full card width, so the
              // control fits without overflow down to 360 logical pixels.
              expandedInsets: EdgeInsets.zero,
              segments: [
                for (final days in DeadlineReminder.allowedDaysBefore)
                  ButtonSegment<int>(
                    value: days,
                    label: Text(_dayLabels[days] ?? '$days days'),
                  ),
              ],
              selected: <int>{selectedDays},
              onSelectionChanged: onChanged == null
                  ? null
                  : (selection) => onChanged!(selection.first),
            ),
          ],
        ),
      ),
    );
  }
}
