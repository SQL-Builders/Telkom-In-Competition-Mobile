import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/notifications/deadline_notification_service.dart';
import 'package:flutter/material.dart';

/// Card that reports the OS notification permission state and offers the
/// permission request action of the Deadline Reminder screen.
class NotificationPermissionCard extends StatelessWidget {
  const NotificationPermissionCard({
    super.key,
    required this.state,
    this.busy = false,
    this.onRequestPermission,
  });

  /// Latest known OS permission state; `null` while it is still being read.
  final NotificationPermissionState? state;

  /// Whether a permission request is in flight; replaces the button label with
  /// a small spinner.
  final bool busy;

  /// Called when the user taps "Allow notifications"; `null` disables the
  /// button.
  final VoidCallback? onRequestPermission;

  @override
  Widget build(BuildContext context) {
    final icon = switch (state) {
      NotificationPermissionState.granted =>
        Icons.notifications_active_outlined,
      NotificationPermissionState.denied => Icons.notifications_off_outlined,
      _ => Icons.notifications_outlined,
    };
    final iconColor = switch (state) {
      NotificationPermissionState.granted => AppColors.success,
      NotificationPermissionState.denied => AppColors.error,
      _ => AppColors.muted,
    };
    final message = switch (state) {
      null => 'Checking notification permission…',
      NotificationPermissionState.granted => 'Notifications are enabled.',
      NotificationPermissionState.denied => 'Notifications are disabled. Enable them to receive deadline reminders.',
      NotificationPermissionState.notDetermined =>
        'Allow notifications to receive deadline reminders.',
    };
    final showAction =
        state != null && state != NotificationPermissionState.granted;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Notifications',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 18, color: iconColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: AppColors.muted,
                    ),
                  ),
                ),
              ],
            ),
            if (showAction) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: busy ? null : onRequestPermission,
                child: busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      )
                    : const Text('Allow notifications'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
