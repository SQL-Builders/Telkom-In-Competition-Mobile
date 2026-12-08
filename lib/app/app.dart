import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/notifications/deadline_notification_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'router.dart';

class TelkomInCompetition extends ConsumerWidget {
  const TelkomInCompetition({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationService = ref.watch(deadlineNotificationServiceProvider);
    if (notificationService is LocalDeadlineNotificationService) {
      notificationService.setOnNotificationTap((competitionId) {
        appRouter.push(
          '/my-competitions/${Uri.encodeComponent(competitionId)}',
        );
      });
    }

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.light,
      routerConfig: appRouter,
    );
  }
}
