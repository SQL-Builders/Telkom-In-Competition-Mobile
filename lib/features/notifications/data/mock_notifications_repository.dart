import '../domain/app_notification.dart';
import 'notifications_repository.dart';

/// Temporary in-memory mock for Notifications UI development.
///
/// Replace with a Supabase-backed implementation once the notifications table
/// contract is ready.
class MockNotificationsRepository implements NotificationsRepository {
  MockNotificationsRepository({List<AppNotification>? seed})
    : _items = List<AppNotification>.of(seed ?? _defaultSeed());

  final List<AppNotification> _items;

  @override
  Future<List<AppNotification>> fetchNotifications() async {
    return List<AppNotification>.unmodifiable(_items);
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    final index = _items.indexWhere((item) => item.id == notificationId);
    if (index != -1) {
      _items[index] = _items[index].copyWith(isRead: true);
    }
  }

  @override
  Future<void> markAllAsRead() async {
    for (var i = 0; i < _items.length; i++) {
      if (!_items[i].isRead) {
        _items[i] = _items[i].copyWith(isRead: true);
      }
    }
  }

  static List<AppNotification> _defaultSeed() {
    return const <AppNotification>[
      AppNotification(
        id: 'notif-1',
        type: NotificationType.deadlineReminder,
        group: NotificationGroup.today,
        title: 'Registration deadline reminder',
        message: 'UI/UX Design Challenge registration is approaching.',
        timeLabel: '10 min ago',
        isRead: false,
        competitionId: 'competition-1',
      ),
      AppNotification(
        id: 'notif-2',
        type: NotificationType.competitionUpdate,
        group: NotificationGroup.today,
        title: 'Competition update',
        message: 'The technical briefing schedule has been published.',
        timeLabel: '2 hours ago',
        isRead: false,
        competitionId: 'competition-1',
      ),
      AppNotification(
        id: 'notif-3',
        type: NotificationType.teamInvitation,
        group: NotificationGroup.earlier,
        title: 'Team invitation',
        message: 'Nadia invited you to join Team Aurora.',
        timeLabel: 'Yesterday',
        isRead: true,
      ),
      AppNotification(
        id: 'notif-4',
        type: NotificationType.recommendation,
        group: NotificationGroup.earlier,
        title: 'New competition for you',
        message: 'Data Insight Competition matches your interests.',
        timeLabel: '12 Mar',
        isRead: true,
        targetRoute: '/explore',
      ),
    ];
  }
}
