import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Card that switches the deadline reminder of the configured competition on
/// or off.
class ReminderToggleCard extends StatelessWidget {
  const ReminderToggleCard({super.key, required this.value, this.onChanged});

  /// Whether the reminder is currently switched on.
  final bool value;

  /// Called when the user flips the switch; `null` disables the switch while a
  /// save is in flight.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Deadline reminder',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Get notified before the deadline.',
                    style: TextStyle(fontSize: 13, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}
