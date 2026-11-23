import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/notifications/deadline_notification_service.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_error_state.dart';
import 'package:app/features/my_competitions/presentation/widgets/notification_permission_card.dart';
import 'package:app/features/notifications/domain/app_notification.dart';
import 'package:app/features/notifications/presentation/providers/notifications_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Full-screen Notifications inbox pushed above the bottom navigation shell.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncNotifications = ref.watch(notificationsControllerProvider);
    final hasUnread = ref.watch(hasUnreadNotificationsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _NotificationsHeader(
            hasUnread: hasUnread,
            onBack: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/home');
              }
            },
            onMarkAllRead: hasUnread
                ? () => _handleMarkAllRead(context, ref)
                : null,
            onOpenSettings: () => _openSettingsSheet(context),
          ),
          Expanded(
            child: asyncNotifications.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
              error: (error, stackTrace) => CompetitionErrorState(
                onRetry: () => ref
                    .read(notificationsControllerProvider.notifier)
                    .refresh(),
              ),
              data: (notifications) {
                if (notifications.isEmpty) {
                  return const _EmptyNotificationsState();
                }

                final todayItems = notifications
                    .where((item) => item.group == NotificationGroup.today)
                    .toList(growable: false);
                final earlierItems = notifications
                    .where((item) => item.group == NotificationGroup.earlier)
                    .toList(growable: false);

                return ListView(
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
                  children: [
                    if (todayItems.isNotEmpty) ...[
                      _SectionLabel(label: NotificationGroup.today.label),
                      const SizedBox(height: 12),
                      for (var i = 0; i < todayItems.length; i++) ...[
                        if (i > 0) const SizedBox(height: 12),
                        _NotificationCard(
                          notification: todayItems[i],
                          onTap: () => _handleNotificationTap(
                            context,
                            ref,
                            todayItems[i],
                          ),
                        ),
                      ],
                    ],
                    if (todayItems.isNotEmpty && earlierItems.isNotEmpty)
                      const SizedBox(height: 22),
                    if (earlierItems.isNotEmpty) ...[
                      _SectionLabel(label: NotificationGroup.earlier.label),
                      const SizedBox(height: 12),
                      for (var i = 0; i < earlierItems.length; i++) ...[
                        if (i > 0) const SizedBox(height: 12),
                        _NotificationCard(
                          notification: earlierItems[i],
                          onTap: () => _handleNotificationTap(
                            context,
                            ref,
                            earlierItems[i],
                          ),
                        ),
                      ],
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleMarkAllRead(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(notificationsControllerProvider.notifier).markAllAsRead();
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not mark notifications as read. Please try again.'),
        ),
      );
    }
  }

  Future<void> _handleNotificationTap(
    BuildContext context,
    WidgetRef ref,
    AppNotification notification,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(notificationsControllerProvider.notifier)
          .markAsRead(notification.id);
    } catch (_) {
      // Keep navigation responsive even if marking as read fails.
    }
    if (!context.mounted) return;

    final competitionId = notification.competitionId;
    if (competitionId != null && competitionId.isNotEmpty) {
      context.push('/my-competitions/${Uri.encodeComponent(competitionId)}');
      return;
    }

    final targetRoute = notification.targetRoute;
    if (targetRoute != null && targetRoute.isNotEmpty) {
      context.go(targetRoute);
      return;
    }

    if (notification.type == NotificationType.teamInvitation) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Team invitations are not available yet.'),
        ),
      );
    }
  }

  Future<void> _openSettingsSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => const _NotificationSettingsSheet(),
    );
  }
}

class _NotificationsHeader extends StatelessWidget {
  const _NotificationsHeader({
    required this.hasUnread,
    required this.onBack,
    required this.onMarkAllRead,
    required this.onOpenSettings,
  });

  final bool hasUnread;
  final VoidCallback onBack;
  final VoidCallback? onMarkAllRead;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
          child: Row(
            children: [
              _HeaderIconButton(
                tooltip: 'Back',
                icon: Icons.chevron_left_rounded,
                iconSize: 22,
                onTap: onBack,
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Text(
                  'Notifications',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              TextButton(
                onPressed: onMarkAllRead,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  disabledForegroundColor: AppColors.muted,
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const Text('Mark all read'),
              ),
              const SizedBox(width: 6),
              _HeaderIconButton(
                tooltip: 'Notification settings',
                icon: Icons.settings_outlined,
                iconSize: 20,
                onTap: onOpenSettings,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.tooltip,
    required this.icon,
    required this.iconSize,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final double iconSize;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(icon, size: iconSize, color: AppColors.ink),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.0,
        color: AppColors.muted,
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.notification, required this.onTap});

  final AppNotification notification;
  final VoidCallback onTap;

  static const _unreadSurface = Color(0xFFFFF8F9);
  static const _unreadBorder = Color(0xFFFAD8DF);

  @override
  Widget build(BuildContext context) {
    final isUnread = !notification.isRead;

    return Material(
      color: isUnread ? _unreadSurface : AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isUnread ? _unreadBorder : AppColors.border,
            ),
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _iconFor(notification.type),
                  size: 20,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                              height: 1.25,
                            ),
                          ),
                        ),
                        if (isUnread) ...[
                          const SizedBox(width: 10),
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(top: 5),
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      notification.message,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w400,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      notification.timeLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _iconFor(NotificationType type) {
    return switch (type) {
      NotificationType.deadlineReminder => Icons.access_time_rounded,
      NotificationType.competitionUpdate => Icons.calendar_today_outlined,
      NotificationType.teamInvitation => Icons.person_outline_rounded,
      NotificationType.recommendation => Icons.auto_awesome_outlined,
    };
  }
}

class _EmptyNotificationsState extends StatelessWidget {
  const _EmptyNotificationsState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.notifications_none_rounded,
                  size: 28,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'No notifications yet',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Deadline reminders, competition updates, and invitations will appear here.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationSettingsSheet extends ConsumerStatefulWidget {
  const _NotificationSettingsSheet();

  @override
  ConsumerState<_NotificationSettingsSheet> createState() =>
      _NotificationSettingsSheetState();
}

class _NotificationSettingsSheetState
    extends ConsumerState<_NotificationSettingsSheet> {
  NotificationPermissionState? _permission;
  bool _requestingPermission = false;

  @override
  void initState() {
    super.initState();
    _loadPermissionState();
  }

  Future<void> _loadPermissionState() async {
    NotificationPermissionState permission;
    try {
      permission = await ref
          .read(deadlineNotificationServiceProvider)
          .getPermissionState();
    } catch (_) {
      permission = NotificationPermissionState.notDetermined;
    }
    if (!mounted) return;
    setState(() => _permission = permission);
  }

  Future<void> _requestPermission() async {
    if (_requestingPermission) return;
    setState(() => _requestingPermission = true);
    NotificationPermissionState result;
    try {
      result = await ref
          .read(deadlineNotificationServiceProvider)
          .requestPermission();
    } catch (_) {
      result = NotificationPermissionState.notDetermined;
    }
    if (!mounted) return;
    setState(() {
      _permission = result;
      _requestingPermission = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(notificationPreferencesProvider);
    final prefsNotifier = ref.read(notificationPreferencesProvider.notifier);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Notification Settings',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 14),
            NotificationPermissionCard(
              state: _permission,
              busy: _requestingPermission,
              onRequestPermission: _requestPermission,
            ),
            const SizedBox(height: 14),
            _PreferenceTile(
              title: 'Registration deadline reminders',
              value: prefs.deadlineReminders,
              onChanged: (value) => prefsNotifier.state = prefs.copyWith(
                deadlineReminders: value,
              ),
            ),
            _PreferenceTile(
              title: 'Competition updates',
              value: prefs.competitionUpdates,
              onChanged: (value) => prefsNotifier.state = prefs.copyWith(
                competitionUpdates: value,
              ),
            ),
            _PreferenceTile(
              title: 'Team invitations',
              value: prefs.teamInvitations,
              onChanged: (value) => prefsNotifier.state = prefs.copyWith(
                teamInvitations: value,
              ),
            ),
            _PreferenceTile(
              title: 'New competition recommendations',
              value: prefs.recommendations,
              onChanged: (value) => prefsNotifier.state = prefs.copyWith(
                recommendations: value,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreferenceTile extends StatelessWidget {
  const _PreferenceTile({
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
      ),
      value: value,
      onChanged: onChanged,
    );
  }
}
