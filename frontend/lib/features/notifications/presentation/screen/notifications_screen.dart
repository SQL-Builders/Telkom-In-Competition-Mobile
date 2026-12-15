import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/l10n/app_locale_provider.dart';
import 'package:app/shared/widgets/skeleton_shimmer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/app_notification.dart';
import '../providers/notification_providers.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  Future<void> _markAllRead(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(notificationsControllerProvider.notifier).markAllAsRead();
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to mark notifications as read.'),
        ),
      );
    }
  }

  Future<void> _onTapNotification(
    BuildContext context,
    WidgetRef ref,
    AppNotification item,
  ) async {
    if (!item.isRead) {
      try {
        await ref
            .read(notificationsControllerProvider.notifier)
            .markAsRead(item.id);
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to update notification status.'),
            ),
          );
        }
      }
    }

    if (!context.mounted) return;

    final refId = item.referenceId;
    if (refId != null && refId.startsWith('team:incoming:')) {
      context.push('/team-finder?tab=incoming');
      return;
    }
    if (refId != null && refId.startsWith('team:mine:')) {
      context.push('/team-finder?tab=mine');
      return;
    }
    if (item.type == NotificationType.team) {
      context.push('/team-finder?tab=incoming');
      return;
    }

    final competitionId = item.competitionId;
    if (competitionId != null && competitionId.isNotEmpty) {
      context.push('/my-competitions/${Uri.encodeComponent(competitionId)}');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(appLocaleProvider);
    final notificationsAsync = ref.watch(notificationsControllerProvider);
    final unreadCount = ref.watch(unreadNotificationCountProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _PageHeader(
              title: AppStrings.t(lang, 'notif.title'),
              action: TextButton(
                onPressed: unreadCount > 0
                    ? () => _markAllRead(context, ref)
                    : null,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(AppStrings.t(lang, 'notif.mark_all')),
              ),
              trailing: _HeaderButton(
                icon: Icons.settings_outlined,
                label: 'Notification settings',
                onTap: () => context.push('/notification-settings'),
              ),
            ),
            Expanded(
              child: notificationsAsync.when(
                skipLoadingOnRefresh: false,
                loading: () => const NotificationSkeletonList(),
                error: (error, _) => _ErrorState(
                  onRetry: () => ref
                      .read(notificationsControllerProvider.notifier)
                      .refresh(),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return RefreshIndicator(
                      onRefresh: () => ref
                          .read(notificationsControllerProvider.notifier)
                          .refresh(),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 80, 20, 24),
                        children: const [_EmptyState()],
                      ),
                    );
                  }

                  final now = DateTime.now();
                  final today = items
                      .where((item) => item.isSameDayAs(now))
                      .toList(growable: false);
                  final earlier = items
                      .where((item) => !item.isSameDayAs(now))
                      .toList(growable: false);

                  return RefreshIndicator(
                    onRefresh: () => ref
                        .read(notificationsControllerProvider.notifier)
                        .refresh(),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 26, 20, 24),
                      children: [
                        if (today.isNotEmpty) ...[
                          const _SectionLabel('TODAY'),
                          const SizedBox(height: 11),
                          for (var i = 0; i < today.length; i++) ...[
                            _NotificationCard(
                              item: today[i],
                              onTap: () =>
                                  _onTapNotification(context, ref, today[i]),
                            ),
                            if (i < today.length - 1 || earlier.isNotEmpty)
                              const SizedBox(height: 10),
                          ],
                        ],
                        if (earlier.isNotEmpty) ...[
                          const _SectionLabel('EARLIER'),
                          const SizedBox(height: 11),
                          for (var i = 0; i < earlier.length; i++) ...[
                            _NotificationCard(
                              item: earlier[i],
                              onTap: () =>
                                  _onTapNotification(context, ref, earlier[i]),
                            ),
                            if (i < earlier.length - 1)
                              const SizedBox(height: 10),
                          ],
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.item, required this.onTap});

  final AppNotification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isUnread = !item.isRead;
    return Material(
      color: isUnread ? const Color(0xFFFFF9FA) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(
          color: isUnread ? const Color(0xFFFFC9D3) : AppColors.border,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          constraints: const BoxConstraints(minHeight: 112),
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _IconTile(icon: item.type.icon),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.title, style: _titleStyle),
                    const SizedBox(height: 3),
                    Text(item.message, style: _bodyStyle),
                    const SizedBox(height: 5),
                    Text(_formatRelativeTime(item.createdAt), style: _timeStyle),
                  ],
                ),
              ),
              if (isUnread)
                Container(
                  width: 7,
                  height: 7,
                  margin: const EdgeInsets.only(top: 1, left: 8),
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.notifications_none_rounded,
          size: 48,
          color: AppColors.muted,
        ),
        SizedBox(height: 12),
        Text(
          'No notifications yet',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        SizedBox(height: 6),
        Text(
          'Updates about deadlines, teams, and competitions will appear here.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Unable to load notifications',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Check your connection and try again.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatRelativeTime(DateTime createdAt) {
  final now = DateTime.now();
  final diff = now.difference(createdAt);

  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24 &&
      createdAt.year == now.year &&
      createdAt.month == now.month &&
      createdAt.day == now.day) {
    return '${diff.inHours} hours ago';
  }

  final yesterday = now.subtract(const Duration(days: 1));
  if (createdAt.year == yesterday.year &&
      createdAt.month == yesterday.month &&
      createdAt.day == yesterday.day) {
    return 'Yesterday';
  }

  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${createdAt.day} ${months[createdAt.month - 1]}';
}

class _PageHeader extends StatelessWidget {
  const _PageHeader({
    required this.title,
    required this.trailing,
    required this.action,
  });

  final String title;
  final Widget trailing;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 14),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          _HeaderButton(
            icon: Icons.chevron_left,
            label: 'Back',
            onTap: () => context.pop(),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
          action,
          const SizedBox(width: 8),
          trailing,
        ],
      ),
    );
  }
}

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(11),
          side: const BorderSide(color: AppColors.borderStrong),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: SizedBox(
            width: icon == Icons.chevron_left ? 38 : 34,
            height: 38,
            child: Icon(icon, size: icon == Icons.chevron_left ? 24 : 19),
          ),
        ),
      ),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: AppColors.primary, size: 20),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
        color: AppColors.muted,
      ),
    );
  }
}

const _titleStyle = TextStyle(
  fontSize: 15,
  fontWeight: FontWeight.w700,
  height: 1.25,
  color: Color(0xFF252932),
);

const _bodyStyle = TextStyle(
  fontSize: 14,
  height: 1.35,
  color: Color(0xFF596170),
);

const _timeStyle = TextStyle(fontSize: 12, color: Color(0xFF8B93A1));
