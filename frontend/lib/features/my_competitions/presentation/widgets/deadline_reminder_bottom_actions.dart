import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Bottom action bar of the Deadline Reminder screen.
///
/// Pinned to the bottom of the full-screen route (the screen is pushed above
/// the shell, so the button is never covered by the bottom navigation). The
/// single full-width Save Reminder button is shown disabled while a save is in
/// flight; the enabled/disabled visuals come from the app theme.
class DeadlineReminderBottomActions extends StatelessWidget {
  const DeadlineReminderBottomActions({
    super.key,
    required this.saving,
    this.onSave,
  });

  /// Whether a save is in flight; replaces the save label with a spinner.
  final bool saving;

  /// Called when Save Reminder is tapped; `null` disables the button.
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: saving ? null : onSave,
            child: saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.textOnPrimary,
                    ),
                  )
                : const Text('Save Reminder'),
          ),
        ),
      ),
    );
  }
}
