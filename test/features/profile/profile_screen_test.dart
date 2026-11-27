import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/profile/presentation/screen/achievements_screen.dart';
import 'package:app/features/profile/presentation/screen/edit_profile_screen.dart';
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

  Widget buildEditProfileSubject() {
    return ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light,
        home: const EditProfileScreen(),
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

  testWidgets('tapping Edit Profile navigates to EditProfileScreen', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject());

    final editProfileTile = find.text('Edit Profile');
    await tester.ensureVisible(editProfileTile);
    await tester.tap(editProfileTile);
    await tester.pumpAndSettle();

    expect(find.byType(EditProfileScreen), findsOneWidget);
    expect(find.text('Change photo'), findsOneWidget);
    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Email address'), findsOneWidget);
    expect(find.text('University'), findsOneWidget);
    expect(find.text('Study program'), findsOneWidget);
    expect(find.text('Short bio'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Save Changes'), findsOneWidget);
  });

  testWidgets('renders EditProfileScreen directly with initial values', (
    tester,
  ) async {
    await tester.pumpWidget(buildEditProfileSubject());

    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('Change photo'), findsOneWidget);
    expect(find.text('JPG or PNG, maximum 2 MB'), findsOneWidget);
    expect(find.text('Mahananta'), findsOneWidget);
    expect(find.text('mahasiswa@telkomuniversity.ac.id'), findsOneWidget);
    expect(find.text('Telkom University'), findsOneWidget);
    expect(find.text('Software Engineering'), findsOneWidget);
    expect(
      find.text(
        'Product design enthusiast and active competition participant.',
      ),
      findsOneWidget,
    );
    expect(find.text('61/120'), findsOneWidget);
  });

  testWidgets('tapping Achievements navigates to AchievementsScreen', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject());

    final achievementsTile = find.text('Achievements');
    await tester.ensureVisible(achievementsTile);
    await tester.tap(achievementsTile);
    await tester.pumpAndSettle();

    expect(find.byType(AchievementsScreen), findsOneWidget);
    expect(find.text('3 achievements'), findsOneWidget);
    expect(find.text('Across 3 competition experiences'), findsOneWidget);
    expect(find.text('1st Runner Up'), findsOneWidget);
    expect(find.text('Best Research Award'), findsOneWidget);
    expect(find.text('Finalist'), findsOneWidget);
  });
}
