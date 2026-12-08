import 'package:app/core/notifications/deadline_notification_service.dart';

/// In-memory test double for [DeadlineNotificationService] logging every call.
class FakeDeadlineNotificationService implements DeadlineNotificationService {
  FakeDeadlineNotificationService({
    this.permissionState = NotificationPermissionState.granted,
    this.requestResult = NotificationPermissionState.granted,
    this.scheduleResult = true,
  });

  /// Permission state reported by [getPermissionState] until
  /// [requestPermission] updates it.
  NotificationPermissionState permissionState;

  /// Permission state returned by [requestPermission] (and stored in
  /// [permissionState]).
  NotificationPermissionState requestResult;

  /// Result returned by [scheduleReminder].
  bool scheduleResult;

  /// Number of [getPermissionState] calls.
  int getPermissionStateCallCount = 0;

  /// Number of [requestPermission] calls.
  int requestPermissionCallCount = 0;

  /// Number of [scheduleReminder] calls.
  int scheduleCallCount = 0;

  /// Number of [cancelReminder] calls.
  int cancelCallCount = 0;

  /// Competition id passed to the last [scheduleReminder] call, if any.
  String? lastScheduledCompetitionId;

  /// Competition title passed to the last [scheduleReminder] call, if any.
  String? lastScheduledTitle;

  /// Deadline passed to the last [scheduleReminder] call, if any.
  DateTime? lastScheduledDeadline;

  /// Days-before passed to the last [scheduleReminder] call, if any.
  int? lastScheduledDaysBefore;

  /// Competition ids passed to [cancelReminder], in call order.
  final List<String> cancelledIds = <String>[];

  @override
  Future<NotificationPermissionState> getPermissionState() async {
    getPermissionStateCallCount++;
    return permissionState;
  }

  @override
  Future<NotificationPermissionState> requestPermission() async {
    requestPermissionCallCount++;
    permissionState = requestResult;
    return requestResult;
  }

  @override
  Future<bool> scheduleReminder({
    required String competitionId,
    required String competitionTitle,
    required DateTime deadline,
    required int daysBefore,
  }) async {
    scheduleCallCount++;
    lastScheduledCompetitionId = competitionId;
    lastScheduledTitle = competitionTitle;
    lastScheduledDeadline = deadline;
    lastScheduledDaysBefore = daysBefore;
    return scheduleResult;
  }

  @override
  Future<void> cancelReminder(String competitionId) async {
    cancelCallCount++;
    cancelledIds.add(competitionId);
  }

  @override
  Future<void> cancelAllReminders() async {
    cancelCallCount++;
    cancelledIds.clear();
  }
}
