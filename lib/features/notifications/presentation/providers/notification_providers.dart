import 'dart:async';

import 'package:app/core/notifications/deadline_notification_service.dart';
import 'package:app/features/profile/presentation/providers/profile_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/notification_repository.dart';
import '../../domain/app_notification.dart';
import '../../domain/notification_preferences.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => NotificationRepository(),
);

final notificationsControllerProvider =
    AsyncNotifierProvider<NotificationsController, List<AppNotification>>(
      NotificationsController.new,
    );

final unreadNotificationCountProvider = Provider<int>((ref) {
  final items = ref.watch(notificationsControllerProvider).valueOrNull;
  if (items == null) return 0;
  return items.where((item) => !item.isRead).length;
});

final notificationPreferencesControllerProvider =
    AsyncNotifierProvider<
      NotificationPreferencesController,
      NotificationPreferences
    >(NotificationPreferencesController.new);

final notificationPermissionProvider =
    FutureProvider.autoDispose<NotificationPermissionState>(
      (ref) =>
          ref.watch(deadlineNotificationServiceProvider).getPermissionState(),
    );

class NotificationsController extends AsyncNotifier<List<AppNotification>> {
  StreamSubscription<List<AppNotification>>? _subscription;

  @override
  Future<List<AppNotification>> build() async {
    ref.watch(authRevisionProvider);
    final repository = ref.watch(notificationRepositoryProvider);
    await _subscription?.cancel();

    final initial = await repository.fetchNotifications();

    _subscription = repository.watchNotifications().listen(
      (items) {
        state = AsyncData(List<AppNotification>.unmodifiable(items));
      },
      onError: (_) {
        // Keep the last fetched list if the realtime channel is unavailable.
      },
    );

    ref.onDispose(() {
      _subscription?.cancel();
      _subscription = null;
    });

    return List<AppNotification>.unmodifiable(initial);
  }

  Future<void> refresh() async {
    final repository = ref.read(notificationRepositoryProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final items = await repository.fetchNotifications();
      return List<AppNotification>.unmodifiable(items);
    });
  }

  Future<void> markAsRead(String notificationId) async {
    final current = state.valueOrNull;
    final target = current?.cast<AppNotification?>().firstWhere(
      (item) => item?.id == notificationId,
      orElse: () => null,
    );
    if (target != null && target.isRead) return;

    await ref.read(notificationRepositoryProvider).markAsRead(notificationId);

    if (current == null) return;
    state = AsyncData(
      List<AppNotification>.unmodifiable(
        current.map(
          (item) =>
              item.id == notificationId ? item.copyWith(isRead: true) : item,
        ),
      ),
    );
  }

  Future<void> markAllAsRead() async {
    final current = state.valueOrNull;
    if (current == null || current.every((item) => item.isRead)) return;

    await ref.read(notificationRepositoryProvider).markAllAsRead();

    state = AsyncData(
      List<AppNotification>.unmodifiable(
        current.map((item) => item.copyWith(isRead: true)),
      ),
    );
  }
}

class NotificationPreferencesController
    extends AsyncNotifier<NotificationPreferences> {
  @override
  Future<NotificationPreferences> build() {
    ref.watch(authRevisionProvider);
    return ref.watch(notificationRepositoryProvider).fetchPreferences();
  }

  Future<NotificationPreferences> save(
    NotificationPreferences preferences,
  ) async {
    final saved = await ref
        .read(notificationRepositoryProvider)
        .savePreferences(preferences);
    state = AsyncData(saved);
    return saved;
  }
}
