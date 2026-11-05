import 'package:app/app/app.dart';
import 'package:app/features/onboarding/presentation/screen/onboarding_screen.dart';
import 'package:app/features/splash/presentation/screen/splash_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app boots: splash shown, then navigates to onboarding', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: TelkomInCompetition()));

    await tester.pump();
    expect(find.byType(SplashScreen), findsOneWidget);

    // SplashScreen schedules a single 4.5-second timer before navigating.
    await tester.pump(const Duration(milliseconds: 4500));

    // pumpAndSettle is safe here: the app contains no repeating/infinite
    // animations (only splash's one-shot 4.5s Timer; onboarding's
    // AnimatedContainer/PageController animations are finite).
    await tester.pumpAndSettle();

    expect(find.byType(OnboardingScreen), findsOneWidget);
  });
}
