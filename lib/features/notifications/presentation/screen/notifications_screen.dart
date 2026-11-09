import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _notifications = <_NotificationItem>[
    const _NotificationItem(
      icon: Icons.access_time_outlined,
      title: 'Registration deadline reminder',
      message: 'UI/UX Design Challenge registration is approaching.',
      time: '10 min ago',
      unread: true,
    ),
    const _NotificationItem(
      icon: Icons.calendar_today_outlined,
      title: 'Competition update',
      message: 'The technical briefing schedule has been published.',
      time: '2 hours ago',
      unread: true,
    ),
    const _NotificationItem(
      icon: Icons.person_outline,
      title: 'Team invitation',
      message: 'Nadia invited you to join Team Aurora.',
      time: 'Yesterday',
    ),
    const _NotificationItem(
      icon: Icons.auto_awesome,
      title: 'New competition for you',
      message: 'Data Insight Competition matches your interests.',
      time: '12 Mar',
    ),
  ];

  void _markAllRead() {
    setState(() {
      for (var i = 0; i < _notifications.length; i++) {
        _notifications[i] = _notifications[i].copyWith(unread: false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _PageHeader(
              title: 'Notifications',
              action: TextButton(
                onPressed: _markAllRead,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Mark all read'),
              ),
              trailing: _HeaderButton(
                icon: Icons.settings_outlined,
                label: 'Notification settings',
                onTap: () => context.push('/notification-settings'),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 26, 20, 24),
                children: [
                  const _SectionLabel('TODAY'),
                  const SizedBox(height: 11),
                  _NotificationCard(item: _notifications[0]),
                  const SizedBox(height: 10),
                  _NotificationCard(item: _notifications[1]),
                  const SizedBox(height: 10),
                  const _SectionLabel('EARLIER'),
                  const SizedBox(height: 11),
                  _NotificationCard(item: _notifications[2]),
                  const SizedBox(height: 10),
                  _NotificationCard(item: _notifications[3]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationItem {
  const _NotificationItem({
    required this.icon,
    required this.title,
    required this.message,
    required this.time,
    this.unread = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final String time;
  final bool unread;

  _NotificationItem copyWith({bool? unread}) => _NotificationItem(
    icon: icon,
    title: title,
    message: message,
    time: time,
    unread: unread ?? this.unread,
  );
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.item});

  final _NotificationItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 112),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: item.unread ? const Color(0xFFFFF9FA) : Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: item.unread ? const Color(0xFFFFC9D3) : AppColors.border,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IconTile(icon: item.icon),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title, style: _titleStyle),
                const SizedBox(height: 3),
                Text(item.message, style: _bodyStyle),
                const SizedBox(height: 5),
                Text(item.time, style: _timeStyle),
              ],
            ),
          ),
          if (item.unread)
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
    );
  }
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
