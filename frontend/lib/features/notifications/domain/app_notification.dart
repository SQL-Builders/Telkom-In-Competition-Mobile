import 'package:flutter/material.dart';

/// Category of an in-app notification stored in `public.notifications`.
enum NotificationType {
  deadline,
  update,
  team,
  recommendation;

  static NotificationType fromWire(String? value) {
    switch (value) {
      case 'deadline':
        return NotificationType.deadline;
      case 'team':
        return NotificationType.team;
      case 'recommendation':
        return NotificationType.recommendation;
      case 'update':
      default:
        return NotificationType.update;
    }
  }

  IconData get icon {
    switch (this) {
      case NotificationType.deadline:
        return Icons.access_time_outlined;
      case NotificationType.update:
        return Icons.calendar_today_outlined;
      case NotificationType.team:
        return Icons.person_outline;
      case NotificationType.recommendation:
        return Icons.auto_awesome;
    }
  }
}

/// Immutable notification record backed by PostgREST `public.notifications`.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.isRead,
    required this.createdAt,
    this.competitionId,
    this.referenceId,
  });

  final String id;
  final NotificationType type;
  final String title;
  final String message;
  final bool isRead;
  final DateTime createdAt;
  final String? competitionId;
  final String? referenceId;

  factory AppNotification.fromMap(Map<String, dynamic> map) {
    final createdRaw = map['created_at'] as String?;
    return AppNotification(
      id: map['id'] as String,
      type: NotificationType.fromWire(map['type'] as String?),
      title: (map['title'] as String?) ?? '',
      message: (map['message'] as String?) ?? '',
      isRead: (map['is_read'] as bool?) ?? false,
      competitionId: map['competition_id'] as String?,
      referenceId: map['reference_id'] as String?,
      createdAt: createdRaw != null
          ? DateTime.parse(createdRaw).toLocal()
          : DateTime.now(),
    );
  }

  bool isSameDayAs(DateTime reference) {
    return createdAt.year == reference.year &&
        createdAt.month == reference.month &&
        createdAt.day == reference.day;
  }

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      type: type,
      title: title,
      message: message,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
      competitionId: competitionId,
      referenceId: referenceId,
    );
  }
}
