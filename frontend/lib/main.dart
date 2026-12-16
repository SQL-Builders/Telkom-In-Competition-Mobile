import 'package:app/core/notifications/deadline_notification_service.dart';
import 'package:app/core/services/auth_session_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final notifications = LocalDeadlineNotificationService();
  AuthSessionService.instance.onSessionCleared = notifications.cancelAllReminders;

  await AuthSessionService.instance.initialize();

  runApp(const ProviderScope(child: TelkomInCompetition()));
}
