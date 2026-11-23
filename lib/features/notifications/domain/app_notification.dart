import 'package:flutter/foundation.dart';

/// Category of an in-app notification, controlling its leading icon and tap
/// behavior.
enum NotificationType {
  deadlineReminder,
  competitionUpdate,
  teamInvitation,
  recommendation,
}

/// Time-bucket section shown on the Notifications screen.
enum NotificationGroup {
  today('TODAY'),
  earlier('EARLIER');

  const NotificationGroup(this.label);

  /// Uppercase section header label displayed above the group's cards.
  final String label;
}

/// Immutable domain model representing a single notification item.
@immutable
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.group,
    required this.title,
    required this.message,
    required this.timeLabel,
    this.isRead = false,
    this.competitionId,
    this.targetRoute,
  });

  final String id;
  final NotificationType type;
  final NotificationGroup group;
  final String title;
  final String message;
  final String timeLabel;
  final bool isRead;

  /// Optional competition identifier for deep-linking to
  /// `/my-competitions/:competitionId`.
  final String? competitionId;

  /// Optional fallback route (e.g. `/explore`) when no competition detail is
  /// linked.
  final String? targetRoute;

  AppNotification copyWith({
    String? id,
    NotificationType? type,
    NotificationGroup? group,
    String? title,
    String? message,
    String? timeLabel,
    bool? isRead,
    String? competitionId,
    String? targetRoute,
  }) {
    return AppNotification(
      id: id ?? this.id,
      type: type ?? this.type,
      group: group ?? this.group,
      title: title ?? this.title,
      message: message ?? this.message,
      timeLabel: timeLabel ?? this.timeLabel,
      isRead: isRead ?? this.isRead,
      competitionId: competitionId ?? this.competitionId,
      targetRoute: targetRoute ?? this.targetRoute,
    );
  }
}
