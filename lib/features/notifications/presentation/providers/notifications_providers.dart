/// Riverpod providers for the Notifications feature.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/mock_notifications_repository.dart';
import '../../data/notifications_repository.dart';
import '../../domain/app_notification.dart';

/// Provides the [NotificationsRepository] used by the feature.
///
/// TODO(api): replace with a Supabase-backed repository when ready.
final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) => MockNotificationsRepository(),
);

/// Owns the loaded notification list and exposes read mutations.
final notificationsControllerProvider =
    AsyncNotifierProvider<NotificationsController, List<AppNotification>>(
      NotificationsController.new,
    );

/// Number of unread notifications across all groups.
final unreadNotificationCountProvider = Provider<int>((ref) {
  final items = ref.watch(notificationsControllerProvider).valueOrNull;
  if (items == null) return 0;
  return items.where((item) => !item.isRead).length;
});

/// Whether at least one notification is still unread.
final hasUnreadNotificationsProvider = Provider<bool>(
  (ref) => ref.watch(unreadNotificationCountProvider) > 0,
);

/// In-app notification category preferences toggled from the settings sheet.
@immutable
class NotificationPreferences {
  const NotificationPreferences({
    this.deadlineReminders = true,
    this.competitionUpdates = true,
    this.teamInvitations = true,
    this.recommendations = true,
  });

  final bool deadlineReminders;
  final bool competitionUpdates;
  final bool teamInvitations;
  final bool recommendations;

  NotificationPreferences copyWith({
    bool? deadlineReminders,
    bool? competitionUpdates,
    bool? teamInvitations,
    bool? recommendations,
  }) {
    return NotificationPreferences(
      deadlineReminders: deadlineReminders ?? this.deadlineReminders,
      competitionUpdates: competitionUpdates ?? this.competitionUpdates,
      teamInvitations: teamInvitations ?? this.teamInvitations,
      recommendations: recommendations ?? this.recommendations,
    );
  }
}

final notificationPreferencesProvider = StateProvider<NotificationPreferences>(
  (ref) => const NotificationPreferences(),
);

class NotificationsController extends AsyncNotifier<List<AppNotification>> {
  @override
  Future<List<AppNotification>> build() =>
      ref.watch(notificationsRepositoryProvider).fetchNotifications();

  /// Marks a single notification as read optimistically and persists it.
  Future<void> markAsRead(String notificationId) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final index = current.indexWhere((item) => item.id == notificationId);
    if (index == -1 || current[index].isRead) return;

    final updated = List<AppNotification>.unmodifiable([
      for (final item in current)
        if (item.id == notificationId) item.copyWith(isRead: true) else item,
    ]);
    state = AsyncData(updated);

    try {
      await ref
          .read(notificationsRepositoryProvider)
          .markAsRead(notificationId);
    } catch (_) {
      state = AsyncData(current);
      rethrow;
    }
  }

  /// Marks all notifications as read optimistically and persists it.
  Future<void> markAllAsRead() async {
    final current = state.valueOrNull;
    if (current == null) return;
    if (current.every((item) => item.isRead)) return;

    final updated = List<AppNotification>.unmodifiable([
      for (final item in current) item.copyWith(isRead: true),
    ]);
    state = AsyncData(updated);

    try {
      await ref.read(notificationsRepositoryProvider).markAllAsRead();
    } catch (_) {
      state = AsyncData(current);
      rethrow;
    }
  }

  /// Reloads the notifications from the repository.
  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(notificationsRepositoryProvider).fetchNotifications(),
    );
  }
}
