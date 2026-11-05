/// Widget tests for the onboarding screen.
///
/// Harness notes:
/// * The screen is pumped directly inside a [ProviderScope] + [MaterialApp];
///   no router is installed because the navigation buttons are never tapped
///   (their production `context.go('/home')` would need a `/home` route).
/// * The asset images (`BrandLogo.png`, `onboarding_illustration*.png`) are
///   declared in `pubspec.yaml` under `assets/images/`, so the test asset
///   bundle resolves them exactly like the splash suite does.
/// * Surface sizes follow the suite-wide technique: `physicalSize` is the
///   logical size times the device pixel ratio, and `takeException()` catches
///   any RenderFlex overflow while the pages are swiped. The page content is
///   scrollable, so a too-tall page scrolls instead of failing.
library;

import 'package:app/features/onboarding/presentation/screen/onboarding_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// ---------------------------------------------------------------------------
// Harness
// ---------------------------------------------------------------------------

/// Pumps the onboarding screen with no overrides.
Future<void> _pumpOnboarding(WidgetTester tester) {
  return tester.pumpWidget(
    const ProviderScope(child: MaterialApp(home: OnboardingScreen())),
  );
}

/// Applies a logical surface size of [logicalSize] to the test view.
void _useSurfaceSize(WidgetTester tester, Size logicalSize) {
  tester.view.physicalSize = logicalSize * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Swipes the [PageView] one page further and settles the snap animation.
Future<void> _swipeToNextPage(WidgetTester tester) async {
  await tester.drag(find.byType(PageView), const Offset(-400, 0));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('320x568 renders and swipes every page without overflow', (
    WidgetTester tester,
  ) async {
    _useSurfaceSize(tester, const Size(320, 568));

    await _pumpOnboarding(tester);
    await tester.pumpAndSettle();
    expect(
      tester.takeException(),
      isNull,
      reason: 'page 1 on a 320x568 screen',
    );
    expect(find.text('Explore every\nopportunity'), findsOneWidget);
    expect(find.byType(PageView), findsOneWidget);

    // Middle page.
    await _swipeToNextPage(tester);
    expect(
      tester.takeException(),
      isNull,
      reason: 'page 2 on a 320x568 screen',
    );
    expect(find.text('Build your best team'), findsOneWidget);
    expect(find.text('Get Started'), findsNothing);

    // Last page: the action switches to "Get Started".
    await _swipeToNextPage(tester);
    expect(
      tester.takeException(),
      isNull,
      reason: 'page 3 on a 320x568 screen',
    );
    expect(find.text('Track every milestone'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
    expect(find.text('Next'), findsNothing);
  });

  testWidgets('360x800 renders the first and last page without overflow', (
    WidgetTester tester,
  ) async {
    _useSurfaceSize(tester, const Size(360, 800));

    await _pumpOnboarding(tester);
    await tester.pumpAndSettle();
    expect(
      tester.takeException(),
      isNull,
      reason: 'page 1 on a 360x800 screen',
    );
    expect(find.text('Explore every\nopportunity'), findsOneWidget);

    await _swipeToNextPage(tester);
    await _swipeToNextPage(tester);
    expect(
      tester.takeException(),
      isNull,
      reason: 'page 3 on a 360x800 screen',
    );
    expect(find.text('Track every milestone'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
  });
}
