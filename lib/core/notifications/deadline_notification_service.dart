import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// OS-level notification permission state used by the Deadline Reminder flow.
enum NotificationPermissionState { granted, denied, notDetermined }

/// Contract for the local notification backing the Deadline Reminder feature.
///
/// The interface is deliberately abstract so the presentation layer can depend
/// on it and unit tests can substitute a fake without touching the real
/// plugin/platform channels.
abstract class DeadlineNotificationService {
  /// Current permission state without triggering any OS prompt.
  Future<NotificationPermissionState> getPermissionState();

  /// Prompts the user for notification permission and reports the outcome.
  Future<NotificationPermissionState> requestPermission();

  /// Schedules (or replaces) the reminder of the competition with
  /// [competitionId].
  ///
  /// The notification fires at 09:00 local time on [deadline] minus
  /// [daysBefore] days. Returns `false` when that fire time is already in the
  /// past (nothing is scheduled in that case). Scheduling the same
  /// [competitionId] again replaces its previous notification instead of
  /// creating a duplicate.
  Future<bool> scheduleReminder({
    required String competitionId,
    required String competitionTitle,
    required DateTime deadline,
    required int daysBefore,
  });

  /// Cancels a previously scheduled reminder of [competitionId], if any.
  Future<void> cancelReminder(String competitionId);
}

/// [DeadlineNotificationService] backed by `flutter_local_notifications` and
/// the `timezone` package.
class LocalDeadlineNotificationService implements DeadlineNotificationService {
  /// Assumed local time zone for this Indonesia-focused app.
  ///
  /// The `timezone` package cannot read the device time zone on its own (that
  /// would need an extra platform plugin), so Asia/Jakarta (WIB) is used as
  /// the local location for every reminder.
  static const String _timeZoneName = 'Asia/Jakarta';

  static const String _channelId = 'deadline_reminders';
  static const String _channelName = 'Deadline Reminders';
  static const String _channelDescription =
      'Pengingat batas waktu pendaftaran kompetisi';

  /// Local wall-clock hour at which reminders fire.
  static const int _reminderHour = 9;

  static const InitializationSettings _initializationSettings =
      InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          // Defer the permission prompt to requestPermission().
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    _channelId,
    _channelName,
    description: _channelDescription,
    importance: Importance.high,
  );

  static const NotificationDetails _notificationDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  void Function(String competitionId)? _onNotificationTap;

  /// Registers a callback invoked when the user taps a delivered deadline
  /// reminder notification carrying a competition id payload.
  void setOnNotificationTap(void Function(String competitionId)? handler) {
    _onNotificationTap = handler;
  }

  AndroidFlutterLocalNotificationsPlugin? get _androidPlugin => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _iosPlugin => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  /// Initializes the timezone database, the plugin and the Android channel
  /// exactly once, lazily, on first use.
  Future<void> _ensureInitialized() async {
    if (_initialized) {
      return;
    }
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation(_timeZoneName));
    await _plugin.initialize(
      settings: _initializationSettings,
      onDidReceiveNotificationResponse: _handleNotificationResponse,
    );
    await _androidPlugin?.createNotificationChannel(_channel);
    _initialized = true;
  }

  void _handleNotificationResponse(NotificationResponse response) {
    final payload = response.payload?.trim();
    if (payload == null || payload.isEmpty) {
      return;
    }
    _onNotificationTap?.call(payload);
  }

  /// Returns the competition id payload if the app was launched by tapping a
  /// deadline reminder notification, or `null` otherwise.
  Future<String?> getInitialNotificationCompetitionId() async {
    await _ensureInitialized();
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp != true) {
      return null;
    }
    final payload = details?.notificationResponse?.payload?.trim();
    if (payload == null || payload.isEmpty) {
      return null;
    }
    return payload;
  }

  @override
  Future<NotificationPermissionState> getPermissionState() async {
    await _ensureInitialized();
    final androidPlugin = _androidPlugin;
    if (androidPlugin != null) {
      final areEnabled = await androidPlugin.areNotificationsEnabled();
      if (areEnabled == null) {
        return NotificationPermissionState.notDetermined;
      }
      return areEnabled
          ? NotificationPermissionState.granted
          : NotificationPermissionState.denied;
    }
    final iosPlugin = _iosPlugin;
    if (iosPlugin != null) {
      final permissions = await iosPlugin.checkPermissions();
      if (permissions == null) {
        return NotificationPermissionState.notDetermined;
      }
      return permissions.isEnabled
          ? NotificationPermissionState.granted
          : NotificationPermissionState.denied;
    }
    // Unknown platform (no plugin implementation): nothing to report.
    return NotificationPermissionState.notDetermined;
  }

  @override
  Future<NotificationPermissionState> requestPermission() async {
    await _ensureInitialized();
    final androidPlugin = _androidPlugin;
    if (androidPlugin != null) {
      // Android 13+ runtime permission; on older versions this reflects the
      // notification setting instead of showing a prompt.
      final isGranted = await androidPlugin.requestNotificationsPermission();
      if (isGranted == null) {
        return NotificationPermissionState.notDetermined;
      }
      return isGranted
          ? NotificationPermissionState.granted
          : NotificationPermissionState.denied;
    }
    final iosPlugin = _iosPlugin;
    if (iosPlugin != null) {
      final isGranted = await iosPlugin.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      if (isGranted == null) {
        return NotificationPermissionState.notDetermined;
      }
      return isGranted
          ? NotificationPermissionState.granted
          : NotificationPermissionState.denied;
    }
    return NotificationPermissionState.notDetermined;
  }

  @override
  Future<bool> scheduleReminder({
    required String competitionId,
    required String competitionTitle,
    required DateTime deadline,
    required int daysBefore,
  }) async {
    await _ensureInitialized();
    if (daysBefore < 1 || daysBefore > 30) {
      return false;
    }
    final fireDate = tz.TZDateTime(
      tz.local,
      deadline.year,
      deadline.month,
      deadline.day - daysBefore,
      _reminderHour,
    );
    if (!fireDate.isAfter(tz.TZDateTime.now(tz.local))) {
      return false;
    }
    final safeTitle = _sanitizeNotificationTitle(competitionTitle);
    await _plugin.zonedSchedule(
      id: _stableNotificationId(competitionId),
      title: 'Deadline Reminder',
      body:
          'Kompetisi "$safeTitle" akan mencapai deadline dalam '
          '$daysBefore hari.',
      scheduledDate: fireDate,
      notificationDetails: _notificationDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: null,
      payload: competitionId,
    );
    return true;
  }

  @override
  Future<void> cancelReminder(String competitionId) async {
    await _ensureInitialized();
    await _plugin.cancel(id: _stableNotificationId(competitionId));
  }

  /// Deterministic 32-bit FNV-1a hash derived from [value] so re-saving,
  /// replacing or cancelling the reminder of the same competition maps to the
  /// same notification id across app restarts (unlike `String.hashCode`).
  static int _stableNotificationId(String value) {
    var hash = 0x811c9dc5;
    for (final unit in value.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash & 0x7fffffff;
  }

  /// Maximum number of competition-title characters kept in the notification
  /// body.
  static const int _maxTitleLength = 80;

  /// Neutral title used when the competition title sanitizes to an empty
  /// string.
  static const String _fallbackTitle = 'kompetisi ini';

  /// Removes control characters and newlines from [title], collapses repeated
  /// spaces, trims the result and truncates it to [_maxTitleLength]
  /// characters so the notification body cannot be broken or spoofed.
  static String _sanitizeNotificationTitle(String title) {
    final sanitized = title
        .replaceAll(RegExp(r'[\x00-\x1F\x7F]'), ' ')
        .replaceAll(RegExp(r' +'), ' ')
        .trim();
    if (sanitized.isEmpty) {
      return _fallbackTitle;
    }
    return sanitized.length <= _maxTitleLength
        ? sanitized
        : sanitized.substring(0, _maxTitleLength);
  }
}

/// Application-wide [DeadlineNotificationService] backed by the real plugin.
final deadlineNotificationServiceProvider =
    Provider<DeadlineNotificationService>(
      (ref) => LocalDeadlineNotificationService(),
    );
