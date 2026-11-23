import '../domain/app_notification.dart';

/// Abstraction over the Notifications data source.
///
/// The presentation layer depends only on this contract so the in-memory mock
/// can be swapped for a Supabase-backed implementation without UI changes.
abstract class NotificationsRepository {
  /// Loads all notifications for the signed-in user.
  Future<List<AppNotification>> fetchNotifications();

  /// Marks a single notification as read.
  Future<void> markAsRead(String notificationId);

  /// Marks every notification as read.
  Future<void> markAllAsRead();
}
