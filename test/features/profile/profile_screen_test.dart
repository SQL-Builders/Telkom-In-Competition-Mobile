import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/profile/presentation/screen/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget buildSubject() {
    return ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light,
        home: const ProfileScreen(),
      ),
    );
  }

  testWidgets('renders profile header, skills card, and all menu items', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject());

    // Header
    expect(find.text('Telkom-In-Competition'), findsOneWidget);
    expect(find.text('M'), findsOneWidget);
    expect(find.text('Mahananta'), findsOneWidget);
    expect(find.text('mahasiswa@telkomuniversity.ac.id'), findsOneWidget);
    expect(find.text('Telkom University'), findsOneWidget);
    expect(find.text('Software Engineering'), findsOneWidget);

    // Interests & skills card
    expect(find.text('Interests & skills'), findsOneWidget);
    expect(find.text('UI/UX Design'), findsOneWidget);
    expect(find.text('Data Science'), findsOneWidget);
    expect(find.text('Figma'), findsOneWidget);
    expect(find.text('+2 more'), findsOneWidget);

    // Menu items
    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('Update your personal information'), findsOneWidget);
    expect(find.text('Interests & Skills'), findsOneWidget);
    expect(find.text('Personalize your recommendations'), findsOneWidget);
    expect(find.text('Competition History'), findsOneWidget);
    expect(find.text('Review your participation journey'), findsOneWidget);
    expect(find.text('Achievements'), findsOneWidget);
    expect(find.text('Awards and competition results'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Account and app preferences'), findsOneWidget);
    expect(find.text('Team Finder · Future'), findsOneWidget);
    expect(
      find.text('Find teammates with complementary skills'),
      findsOneWidget,
    );
  });

  testWidgets('tapping +2 more expands and collapses extra skills', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject());

    expect(find.text('Flutter'), findsNothing);
    expect(find.text('Product Design'), findsNothing);

    await tester.tap(find.text('+2 more'));
    await tester.pumpAndSettle();

    expect(find.text('Flutter'), findsOneWidget);
    expect(find.text('Product Design'), findsOneWidget);
    expect(find.text('Show less'), findsOneWidget);

    await tester.tap(find.text('Show less'));
    await tester.pumpAndSettle();

    expect(find.text('Flutter'), findsNothing);
    expect(find.text('+2 more'), findsOneWidget);
  });

  testWidgets('tapping Team Finder shows coming soon dialog', (tester) async {
    await tester.pumpWidget(buildSubject());

    final tile = find.text('Team Finder · Future');
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await tester.pumpAndSettle();

    expect(find.text('Coming soon'), findsOneWidget);
    expect(
      find.text(
        'We’re working on a way to help you find teammates with complementary skills.',
      ),
      findsOneWidget,
    );
  });
}
