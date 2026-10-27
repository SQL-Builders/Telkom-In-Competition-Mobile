import 'package:app/features/explore/presentation/screen/explore_screen.dart';
import 'package:app/features/home/presentation/screen/home_screen.dart';
import 'package:app/features/my_competitions/presentation/screen/competition_detail_screen.dart';
import 'package:app/features/my_competitions/presentation/screen/my_competitions_screen.dart';
import 'package:app/features/onboarding/presentation/screen/onboarding_screen.dart';
import 'package:app/features/profile/presentation/screen/profile_screen.dart';
import 'package:app/features/splash/presentation/screen/splash_screen.dart';
import 'package:go_router/go_router.dart';

import 'shell/app_shell.dart';

final appRouter = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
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
              routes: [
                GoRoute(
                  path: ':competitionId',
                  builder: (context, state) => CompetitionDetailScreen(
                    competitionId: state.pathParameters['competitionId']!,
                  ),
                ),
              ],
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
