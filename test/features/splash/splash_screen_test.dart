/// Widget tests for the light, minimal splash screen and its single one-shot
/// entrance animation.
///
/// Harness notes:
/// * The production `appRouter` is deliberately avoided (same caution as the
///   `my_competitions` suite): it boots at `/splash` and shares navigation
///   state across every widget test. Each pump builds a *local* [GoRouter]
///   whose `/onboarding` route renders a static placeholder, so the screen's
///   `context.go('/onboarding')` is observable without booting the onboarding
///   feature.
/// * The screen schedules exactly one 4.5-second [Timer] before navigating. Every
///   test pumps past that deadline and settles, so neither the timer nor the
///   entrance ticker can outlive the test.
/// * The entrance animation is observed through the logo's [FadeTransition]
///   opacity only; no other internals are asserted and no golden files are
///   used.
library;

import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/splash/presentation/screen/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

// ---------------------------------------------------------------------------
// Harness
// ---------------------------------------------------------------------------

/// Copy rendered by the placeholder `/onboarding` route.
const String _onboardingCopy = 'onboarding-placeholder';

/// Builds a fresh local router.
///
/// A new [GoRouter] per call keeps navigation state fully isolated between
/// tests and between the two device-size iterations inside a single test, so
/// nothing can bleed through the shared `appRouter`.
GoRouter _splashRouter() {
  return GoRouter(
    initialLocation: '/splash',
    routes: <RouteBase>[
      GoRoute(
        path: '/splash',
        builder: (BuildContext context, GoRouterState state) =>
            const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (BuildContext context, GoRouterState state) =>
            const Scaffold(body: Text(_onboardingCopy)),
      ),
    ],
  );
}

/// Pumps the splash screen inside a [ProviderScope] and a local router.
Future<void> _pumpSplash(WidgetTester tester) {
  return tester.pumpWidget(
    ProviderScope(
      child: MaterialApp.router(
        routerConfig: _splashRouter(),
        theme: AppTheme.light,
      ),
    ),
  );
}

/// The [FadeTransition] that fades in the splash emblem ([Image]).
///
/// The route itself is also wrapped in a `FadeTransition` by Material's page
/// transition, so the ancestor walk matches more than one widget. Ancestors
/// are visited closest-first, so `.first` is the screen's own logo fade.
Finder _logoFade() => find
    .ancestor(of: find.byType(Image), matching: find.byType(FadeTransition))
    .first;

/// Current opacity of the logo's entrance animation.
double _logoOpacity(WidgetTester tester) =>
    tester.widget<FadeTransition>(_logoFade()).opacity.value;

/// Lets the splash's single 4.5-second navigation timer fire and settles the
/// route transition so the timer cannot outlive the test.
Future<void> _completeNavigation(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 4500));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renders the brand elements, then navigates to /onboarding', (
    WidgetTester tester,
  ) async {
    await _pumpSplash(tester);

    // Walk past the 1800 ms entrance animation so every faded element is in
    // its final state before the copy is asserted.
    await tester.pump(const Duration(milliseconds: 1900));

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('Telkom-In-Competition'), findsOneWidget);
    expect(find.text('Telkom University'), findsOneWidget);
    expect(find.text('Competition Management Platform'), findsOneWidget);
    expect(find.text('Memuat data kompetisi · v1.0.0'), findsOneWidget);
    expect(
      find.byType(Image),
      findsOneWidget,
      reason: 'the logo mark renders exactly one emblem image',
    );
    expect(find.text(_onboardingCopy), findsNothing);

    // 1900 ms elapsed + 4.5 s -> the navigation timer has fired.
    await _completeNavigation(tester);

    expect(find.byType(SplashScreen), findsNothing);
    expect(
      find.text(_onboardingCopy),
      findsOneWidget,
      reason: 'context.go("/onboarding") must replace the splash route',
    );
  });

  testWidgets('compact and large phone sizes render without overflow', (
    WidgetTester tester,
  ) async {
    const sizes = <(String, Size, double)>[
      ('compact 320x568', Size(320, 568), 3),
      ('large 428x926', Size(428, 926), 3),
    ];

    for (final (label, logicalSize, ratio) in sizes) {
      tester.view.physicalSize = logicalSize * ratio;
      tester.view.devicePixelRatio = ratio;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await _pumpSplash(tester);

      // Walk the 1800 ms entrance animation in six 300 ms steps, checking
      // after every frame that no layout overflow (or other) exception fired.
      for (var step = 0; step < 6; step++) {
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          tester.takeException(),
          isNull,
          reason: '$label: animation step $step must not overflow',
        );
      }

      expect(
        find.byType(Image),
        findsOneWidget,
        reason: '$label: the emblem must be laid out at every size',
      );
      expect(
        _logoOpacity(tester),
        moreOrLessEquals(1.0, epsilon: 0.001),
        reason: '$label: the entrance animation must have completed',
      );

      // Finish the screen's own navigation so its timer is consumed.
      await _completeNavigation(tester);
      expect(
        tester.takeException(),
        isNull,
        reason: '$label: navigation must not overflow',
      );
      expect(
        find.text(_onboardingCopy),
        findsOneWidget,
        reason: '$label: the splash must navigate to /onboarding',
      );
    }
  });

  testWidgets('entrance animation runs once and never restarts', (
    WidgetTester tester,
  ) async {
    await _pumpSplash(tester);

    // Mid-flight: partially faded in (150 ms of 1800 ms).
    await tester.pump(const Duration(milliseconds: 150));
    final midOpacity = _logoOpacity(tester);
    expect(
      midOpacity,
      greaterThan(0.0),
      reason: 'the logo must have started fading in',
    );
    expect(
      midOpacity,
      lessThan(1.0),
      reason: 'the logo must not be fully faded in mid-animation',
    );

    // 150 ms + 1650 ms = 1800 ms -> completed at exactly full opacity.
    await tester.pump(const Duration(milliseconds: 1650));
    expect(_logoOpacity(tester), moreOrLessEquals(1.0, epsilon: 0.001));

    // Another 1800 ms must not restart the one-shot animation (3600 ms total,
    // still short of the 4.5-second navigation deadline).
    await tester.pump(const Duration(milliseconds: 1800));
    expect(
      _logoOpacity(tester),
      moreOrLessEquals(1.0, epsilon: 0.001),
      reason: 'the entrance animation must run exactly once',
    );
    expect(tester.takeException(), isNull);

    // 3600 ms + 4.5 s -> finish the single navigation timer cleanly.
    await _completeNavigation(tester);
    expect(find.text(_onboardingCopy), findsOneWidget);
  });

  testWidgets('reduced motion renders the final state on the first frame', (
    WidgetTester tester,
  ) async {
    // `disableAnimations` is honoured by the screen through
    // `MediaQuery.maybeDisableAnimationsOf`, which reads this platform value.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await _pumpSplash(tester);

    // A single frame is enough: initState + didChangeDependencies jump the
    // controller straight to its final value, so nothing is scheduled.
    expect(
      _logoOpacity(tester),
      moreOrLessEquals(1.0, epsilon: 0.001),
      reason: 'reduced motion must apply the final state immediately',
    );
    expect(tester.takeException(), isNull);

    await _completeNavigation(tester);
    expect(find.text(_onboardingCopy), findsOneWidget);
  });
}
