import 'package:app/core/services/auth_session_service.dart';
import 'package:app/features/auth/presentation/screen/complete_profile_screen.dart';
import 'package:app/features/auth/presentation/screen/login_screen.dart';
import 'package:app/features/auth/presentation/screen/register_screen.dart';
import 'package:app/features/auth/presentation/screen/reset_password_screen.dart';
import 'package:app/features/auth/presentation/screen/verify_otp_screen.dart';
import 'package:app/features/bookmarks/presentation/screen/bookmarks_screen.dart';
import 'package:app/features/calender/presentation/screen/calender_screen.dart';
import 'package:app/features/explore/presentation/screen/explore_screen.dart';
import 'package:app/features/home/presentation/screen/home_screen.dart';
import 'package:app/features/my_competitions/domain/competition_participation.dart';
import 'package:app/features/my_competitions/presentation/screen/competition_detail_screen.dart';
import 'package:app/features/my_competitions/presentation/screen/deadline_reminder_screen.dart';
import 'package:app/features/my_competitions/presentation/screen/my_competitions_screen.dart';
import 'package:app/features/my_competitions/presentation/screen/update_status_screen.dart';
import 'package:app/features/notifications/presentation/screen/notification_settings_screen.dart';
import 'package:app/features/notifications/presentation/screen/notifications_screen.dart';
import 'package:app/features/onboarding/presentation/screen/onboarding_screen.dart';
import 'package:app/features/profile/presentation/screen/achievements_screen.dart';
import 'package:app/features/profile/presentation/screen/competition_history_screen.dart';
import 'package:app/features/profile/presentation/screen/edit_profile_screen.dart';
import 'package:app/features/profile/presentation/screen/interests_skills_screen.dart';
import 'package:app/features/profile/presentation/screen/profile_screen.dart';
import 'package:app/features/splash/presentation/screen/splash_screen.dart';
import 'package:app/features/team_finder/presentation/screen/team_finder_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'shell/app_shell.dart';

/// Root navigator, keyed so full-screen routes can be pushed above the shell.
final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final appRouter = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: '/splash',
  refreshListenable: AuthSessionService.instance.authStateListenable,
  redirect: (context, state) {
    if (!AuthSessionService.instance.isInitialized) return null;

    final location = state.matchedLocation;
    if (location == '/splash') return null;

    final isPublicRoute = location == '/onboarding' ||
        location == '/login' ||
        location == '/register' ||
        location == '/verify-otp' ||
        location == '/reset-password';

    final loggedIn = AuthSessionService.instance.hasActiveSession;
    final needsProfileOnboarding = loggedIn &&
        !(AuthSessionService.instance.currentSession?.profileCompleted ?? true);

    if (!loggedIn && !isPublicRoute) {
      return '/login';
    }
    if (needsProfileOnboarding && location != '/complete-profile') {
      return '/complete-profile';
    }
    if (loggedIn &&
        !needsProfileOnboarding &&
        (isPublicRoute || location == '/complete-profile')) {
      return '/home';
    }
    return null;
  },
  routes: [
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(
      path: '/register',
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: '/verify-otp',
      builder: (context, state) {
        final extra = state.extra;
        final map = extra is Map<String, dynamic> ? extra : const <String, dynamic>{};
        return VerifyOtpScreen(
          email: (map['email'] as String?) ??
              state.uri.queryParameters['email'] ??
              '',
          devOtp: map['devOtp'] as String?,
        );
      },
    ),
    GoRoute(
      path: '/complete-profile',
      builder: (context, state) => const CompleteProfileScreen(),
    ),
    GoRoute(
      path: '/reset-password',
      builder: (context, state) => const ResetPasswordScreen(),
    ),
    GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
    GoRoute(
      path: '/notifications',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const NotificationsScreen(),
    ),
    GoRoute(
      path: '/notification-settings',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const NotificationSettingsScreen(),
    ),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),

    GoRoute(
      path: '/calendar',
      name: 'calendar',
      builder: (context, state) => const CalendarScreen(),
    ),
    GoRoute(
      path: '/bookmarks',
      name: 'bookmarks',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const BookmarksScreen(),
    ),
    // Competition Detail spec §13: full-screen route pushed above the shell so
    // the bottom action area is not covered by the bottom navigation. The
    // screen resolves its participation from the controller by id (so it
    // auto-refreshes after status/bookmark changes), hence no navigation extra.
    GoRoute(
      path: '/my-competitions/:competitionId',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => CompetitionDetailScreen(
        competitionId: state.pathParameters['competitionId']!,
      ),
    ),
    // Update Status spec §9: full-screen route pushed above the shell so the
    // bottom action buttons are not covered by the bottom navigation. The
    // participation travels as the navigation extra; an unexpected extra type
    // resolves to the screen's defensive "not found" state.
    GoRoute(
      path: '/my-competitions/:competitionId/update-status',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) {
        final extra = state.extra;
        return UpdateStatusScreen(
          participation: extra is CompetitionParticipation ? extra : null,
        );
      },
    ),
    // Deadline Reminder spec: full-screen route pushed above the shell. The
    // screen resolves its participation from the controller by id (same as
    // Competition Detail), hence no navigation extra.
    GoRoute(
      path: '/my-competitions/:competitionId/deadline-reminder',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => DeadlineReminderScreen(
        competitionId: state.pathParameters['competitionId']!,
      ),
    ),
    GoRoute(
      path: '/profile/edit',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const EditProfileScreen(),
    ),
    GoRoute(
      path: '/profile/interests-skills',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const InterestsSkillsScreen(),
    ),
    GoRoute(
      path: '/profile/achievements',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const AchievementsScreen(),
    ),
    GoRoute(
      path: '/profile/history',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const CompetitionHistoryScreen(),
    ),
    GoRoute(
      path: '/team-finder',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => TeamFinderScreen(
        initialQuery: state.uri.queryParameters['q'],
        initialTab: state.uri.queryParameters['tab'],
      ),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return AppShell(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => const HomeScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/explore',
              builder: (context, state) => const ExploreScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/my-competitions',
              builder: (context, state) => const MyCompetitionsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/profile',
              builder: (context, state) => const ProfileScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);
