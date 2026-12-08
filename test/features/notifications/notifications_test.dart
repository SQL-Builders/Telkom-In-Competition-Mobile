import 'dart:async';

import 'package:app/core/notifications/deadline_notification_service.dart';
import 'package:app/features/home/presentation/widgets/home_header.dart';
import 'package:app/features/notifications/data/notification_repository.dart';
import 'package:app/features/notifications/domain/app_notification.dart';
import 'package:app/features/notifications/domain/notification_preferences.dart';
import 'package:app/features/notifications/presentation/providers/notification_providers.dart';
import 'package:app/features/notifications/presentation/screen/notification_settings_screen.dart';
import 'package:app/features/notifications/presentation/screen/notifications_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeNotificationRepository extends NotificationRepository {
  _FakeNotificationRepository({
    List<AppNotification>? initialNotifications,
    NotificationPreferences? initialPreferences,
  }) : _items = List<AppNotification>.from(initialNotifications ?? const []),
       _preferences = initialPreferences ?? NotificationPreferences.defaults;

  List<AppNotification> _items;
  NotificationPreferences _preferences;
  int markAsReadCalls = 0;
  int markAllAsReadCalls = 0;
  int savePreferencesCalls = 0;

  @override
  Future<List<AppNotification>> fetchNotifications() async =>
      List<AppNotification>.unmodifiable(_items);

  @override
  Stream<List<AppNotification>> watchNotifications() => const Stream.empty();

  @override
  Future<void> markAsRead(String notificationId) async {
    markAsReadCalls++;
    _items = _items
        .map(
          (item) =>
              item.id == notificationId ? item.copyWith(isRead: true) : item,
        )
        .toList(growable: false);
  }

  @override
  Future<void> markAllAsRead() async {
    markAllAsReadCalls++;
    _items = _items
        .map((item) => item.copyWith(isRead: true))
        .toList(growable: false);
  }

  @override
  Future<NotificationPreferences> fetchPreferences() async => _preferences;

  @override
  Future<NotificationPreferences> savePreferences(
    NotificationPreferences preferences,
  ) async {
    savePreferencesCalls++;
    _preferences = preferences;
    return _preferences;
  }
}

class _FakePermissionService implements DeadlineNotificationService {
  _FakePermissionService(this.state);

  NotificationPermissionState state;

  @override
  Future<void> cancelReminder(String competitionId) async {}

  @override
  Future<void> cancelAllReminders() async {}

  @override
  Future<NotificationPermissionState> getPermissionState() async => state;

  @override
  Future<NotificationPermissionState> requestPermission() async {
    state = NotificationPermissionState.granted;
    return state;
  }

  @override
  Future<bool> scheduleReminder({
    required String competitionId,
    required String competitionTitle,
    required DateTime deadline,
    required int daysBefore,
  }) async => true;
}

void main() {
  testWidgets(
    'NotificationsScreen loads items, marks single item read, and marks all read',
    (tester) async {
      final now = DateTime.now();
      final repo = _FakeNotificationRepository(
        initialNotifications: [
          AppNotification(
            id: 'n1',
            type: NotificationType.deadline,
            title: 'Deadline soon',
            message: 'Register before midnight.',
            isRead: false,
            createdAt: now.subtract(const Duration(minutes: 5)),
          ),
          AppNotification(
            id: 'n2',
            type: NotificationType.team,
            title: 'Team invite',
            message: 'Nadia invited you.',
            isRead: false,
            createdAt: now.subtract(const Duration(days: 1)),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationRepositoryProvider.overrideWithValue(repo),
          ],
          child: const MaterialApp(home: NotificationsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('TODAY'), findsOneWidget);
      expect(find.text('EARLIER'), findsOneWidget);
      expect(find.text('Deadline soon'), findsOneWidget);
      expect(find.text('Team invite'), findsOneWidget);

      await tester.tap(find.text('Deadline soon'));
      await tester.pumpAndSettle();
      expect(repo.markAsReadCalls, 1);

      await tester.tap(find.text('Mark all read'));
      await tester.pumpAndSettle();
      expect(repo.markAllAsReadCalls, 1);
    },
  );

  testWidgets(
    'NotificationSettingsScreen loads, saves preferences, and updates OS permission',
    (tester) async {
      final repo = _FakeNotificationRepository(
        initialPreferences: const NotificationPreferences(
          deadlineReminders: true,
          relevantCompetitions: false,
          competitionUpdates: true,
        ),
      );
      final permissionService = _FakePermissionService(
        NotificationPermissionState.denied,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationRepositoryProvider.overrideWithValue(repo),
            deadlineNotificationServiceProvider.overrideWithValue(
              permissionService,
            ),
          ],
          child: const MaterialApp(home: NotificationSettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Denied'), findsOneWidget);

      await tester.tap(find.text('Denied'));
      await tester.pumpAndSettle();
      expect(find.text('Allowed'), findsOneWidget);

      await tester.tap(find.text('Save Preferences'));
      await tester.pumpAndSettle();
      expect(repo.savePreferencesCalls, 1);
      expect(find.text('Preferences saved'), findsOneWidget);
    },
  );

  testWidgets('HomeHeader renders without errors with unread count', (
    tester,
  ) async {
    final repo = _FakeNotificationRepository(
      initialNotifications: [
        AppNotification(
          id: 'n1',
          type: NotificationType.update,
          title: 'Update',
          message: 'Body',
          isRead: false,
          createdAt: DateTime.now(),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [notificationRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(home: Scaffold(body: HomeHeader())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);
  });
}
