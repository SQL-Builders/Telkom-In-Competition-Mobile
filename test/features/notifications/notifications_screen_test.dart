import 'package:app/core/notifications/deadline_notification_service.dart';
import 'package:app/features/home/presentation/widgets/home_header.dart';
import 'package:app/features/my_competitions/presentation/screen/competition_detail_screen.dart';
import 'package:app/features/notifications/data/mock_notifications_repository.dart';
import 'package:app/features/notifications/presentation/providers/notifications_providers.dart';
import 'package:app/features/notifications/presentation/screen/notifications_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../my_competitions/deadline_reminder_fakes.dart';

GoRouter _buildTestRouter({String initialLocation = '/home'}) {
  final rootKey = GlobalKey<NavigatorState>(debugLabel: 'notif-test-root');
  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/home',
        builder: (context, state) => const Scaffold(
          body: SafeArea(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: HomeHeader(),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/explore',
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('Explore Placeholder'))),
      ),
      GoRoute(
        path: '/notifications',
        parentNavigatorKey: rootKey,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/my-competitions/:competitionId',
        parentNavigatorKey: rootKey,
        builder: (context, state) => CompetitionDetailScreen(
          competitionId: state.pathParameters['competitionId']!,
        ),
      ),
    ],
  );
}

Future<void> _pumpNotificationsApp(
  WidgetTester tester, {
  String initialLocation = '/notifications',
  MockNotificationsRepository? repository,
}) {
  return tester.pumpWidget(
    ProviderScope(
      overrides: [
        notificationsRepositoryProvider.overrideWithValue(
          repository ?? MockNotificationsRepository(),
        ),
        deadlineNotificationServiceProvider.overrideWithValue(
          FakeDeadlineNotificationService(),
        ),
      ],
      child: MaterialApp.router(
        routerConfig: _buildTestRouter(initialLocation: initialLocation),
      ),
    ),
  );
}

void main() {
  testWidgets('renders TODAY and EARLIER groups with all 4 mock items', (
    WidgetTester tester,
  ) async {
    await _pumpNotificationsApp(tester);
    await tester.pumpAndSettle();

    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Mark all read'), findsOneWidget);
    expect(find.text('TODAY'), findsOneWidget);
    expect(find.text('EARLIER'), findsOneWidget);

    expect(find.text('Registration deadline reminder'), findsOneWidget);
    expect(
      find.text('UI/UX Design Challenge registration is approaching.'),
      findsOneWidget,
    );
    expect(find.text('10 min ago'), findsOneWidget);

    expect(find.text('Competition update'), findsOneWidget);
    expect(
      find.text('The technical briefing schedule has been published.'),
      findsOneWidget,
    );
    expect(find.text('2 hours ago'), findsOneWidget);

    expect(find.text('Team invitation'), findsOneWidget);
    expect(find.text('Nadia invited you to join Team Aurora.'), findsOneWidget);
    expect(find.text('Yesterday'), findsOneWidget);

    expect(find.text('New competition for you'), findsOneWidget);
    expect(
      find.text('Data Insight Competition matches your interests.'),
      findsOneWidget,
    );
    expect(find.text('12 Mar'), findsOneWidget);
  });

  testWidgets('HomeHeader bell opens Notifications and syncs unread dot', (
    WidgetTester tester,
  ) async {
    await _pumpNotificationsApp(tester, initialLocation: '/home');
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('home_notifications_unread_dot')),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(Icons.notifications_none_rounded));
    await tester.pumpAndSettle();

    expect(find.byType(NotificationsScreen), findsOneWidget);

    await tester.tap(find.text('Mark all read'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.chevron_left_rounded));
    await tester.pumpAndSettle();

    expect(find.byType(HomeHeader), findsOneWidget);
    expect(
      find.byKey(const ValueKey('home_notifications_unread_dot')),
      findsNothing,
    );
  });

  testWidgets('tapping deadline reminder navigates to detail screen and back', (
    WidgetTester tester,
  ) async {
    await _pumpNotificationsApp(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Registration deadline reminder'));
    await tester.pumpAndSettle();

    expect(find.byType(CompetitionDetailScreen), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    expect(find.byType(NotificationsScreen), findsOneWidget);
  });

  testWidgets('tapping recommendation navigates to explore', (
    WidgetTester tester,
  ) async {
    await _pumpNotificationsApp(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.text('New competition for you'));
    await tester.pumpAndSettle();

    expect(find.text('Explore Placeholder'), findsOneWidget);
  });

  testWidgets('tapping team invitation shows safe snackbar', (
    WidgetTester tester,
  ) async {
    await _pumpNotificationsApp(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Team invitation'));
    await tester.pumpAndSettle();

    expect(
      find.text('Team invitations are not available yet.'),
      findsOneWidget,
    );
  });

  testWidgets('tapping settings gear opens Notification Settings sheet', (
    WidgetTester tester,
  ) async {
    await _pumpNotificationsApp(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Notification Settings'), findsOneWidget);
    expect(find.text('Registration deadline reminders'), findsOneWidget);
  });
}
