import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Bottom action bar of the Update Status screen.
///
/// Pinned to the bottom of the full-screen route (the screen is pushed above
/// the shell, so these buttons are never covered by the bottom navigation).
/// Save is wider than Cancel and shown disabled while the selection is
/// unchanged or a save is in flight; the enabled/disabled visuals come from
/// the app theme.
class UpdateStatusBottomActions extends StatelessWidget {
  const UpdateStatusBottomActions({
    super.key,
    this.onCancel,
    this.onSave,
    this.saving = false,
  });

  /// Called when Cancel is tapped; `null` disables the button.
  final VoidCallback? onCancel;

  /// Called when Save Changes is tapped; `null` disables the button.
  final VoidCallback? onSave;

  /// Whether a save is in flight; replaces the save label with a spinner.
  final bool saving;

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
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: OutlinedButton(
                onPressed: onCancel,
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: FilledButton(
                onPressed: onSave,
                child: saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.textOnPrimary,
                        ),
                      )
                    : const Text('Save Changes'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
