import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/l10n/app_locale_provider.dart';
import 'package:app/core/notifications/deadline_notification_service.dart';
import 'package:app/core/services/auth_session_service.dart';
import 'package:app/features/my_competitions/presentation/providers/deadline_reminder_providers.dart';
import 'package:app/features/my_competitions/presentation/providers/my_competitions_providers.dart';
import 'package:app/features/team_finder/presentation/screen/team_finder_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/profile_provider.dart';
import '../widgets/interests_skills_card.dart';
import '../widgets/profile_header.dart';
import '../widgets/profile_menu_card.dart';
import 'achievements_screen.dart';
import 'competition_history_screen.dart';
import 'edit_profile_screen.dart';
import 'interests_skills_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  void _openEditProfile() {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      context.push('/profile/edit');
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const EditProfileScreen()),
      );
    }
  }

  void _openInterestsSkills() {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      context.push('/profile/interests-skills');
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const InterestsSkillsScreen(),
        ),
      );
    }
  }

  void _openAchievements() {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      context.push('/profile/achievements');
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const AchievementsScreen()),
      );
    }
  }

  void _openCompetitionHistory() {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      context.push('/profile/history');
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const CompetitionHistoryScreen(),
        ),
      );
    }
  }

  void _showComingSoonSnackBar(String featureName) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$featureName is coming soon.')),
    );
  }

  void _openTeamFinder() {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      context.push('/team-finder');
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const TeamFinderScreen()),
      );
    }
  }

  void _openSettingsSheet() {
    final hasSession = AuthSessionService.instance.hasActiveSession;
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(
                  Icons.notifications_outlined,
                  color: AppColors.primary,
                ),
                title: const Text(
                  'Notification Settings',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text('Manage deadline and reminder alerts'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  final router = GoRouter.maybeOf(context);
                  if (router != null) {
                    context.push('/notification-settings');
                  } else {
                    _showComingSoonSnackBar('Notification Settings');
                  }
                },
              ),
              if (hasSession) ...[
                const Divider(),
                ListTile(
                  leading: const Icon(
                    Icons.logout_rounded,
                    color: AppColors.error,
                  ),
                  title: const Text(
                    'Sign Out',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.error,
                    ),
                  ),
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    await AuthSessionService.instance.logout();
                    await ref
                        .read(deadlineNotificationServiceProvider)
                        .cancelAllReminders();
                    ref.invalidate(myCompetitionsControllerProvider);
                    ref.invalidate(deadlineReminderRepositoryProvider);
                    if (!mounted) return;
                    final router = GoRouter.maybeOf(context);
                    if (router != null) {
                      context.go('/login');
                    }
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _openLanguagePicker() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        final current = ref.read(appLocaleProvider);
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              const Text(
                'Language / Bahasa',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              for (final option in AppLanguage.values)
                ListTile(
                  leading: Icon(
                    current == option
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: current == option
                        ? AppColors.primary
                        : AppColors.muted,
                  ),
                  title: Text(option.label),
                  onTap: () {
                    ref.read(appLocaleProvider.notifier).setLanguage(option);
                    Navigator.of(sheetContext).pop();
                  },
                ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final lang = ref.watch(appLocaleProvider);

    final menuItems = <ProfileMenuItemData>[
      ProfileMenuItemData(
        icon: Icons.translate_rounded,
        title: '${AppStrings.t(lang, 'profile.language')} (${lang.shortLabel})',
        subtitle: AppStrings.t(lang, 'profile.language_subtitle'),
        onTap: _openLanguagePicker,
      ),
      ProfileMenuItemData(
        icon: Icons.edit_outlined,
        title: 'Edit Profile',
        subtitle: 'Update your personal information',
        onTap: _openEditProfile,
      ),
      ProfileMenuItemData(
        icon: Icons.auto_awesome_outlined,
        title: 'Interests & Skills',
        subtitle: 'Personalize your recommendations',
        onTap: _openInterestsSkills,
      ),
      ProfileMenuItemData(
        icon: Icons.history_rounded,
        title: 'Competition History',
        subtitle: 'Review your participation journey',
        onTap: _openCompetitionHistory,
      ),
      ProfileMenuItemData(
        icon: Icons.workspace_premium_outlined,
        title: 'Achievements',
        subtitle: 'Awards and competition results',
        onTap: _openAchievements,
      ),
      ProfileMenuItemData(
        icon: Icons.settings_outlined,
        title: 'Settings',
        subtitle: 'Account and app preferences',
        onTap: _openSettingsSheet,
      ),
      ProfileMenuItemData(
        icon: Icons.person_outline_rounded,
        title: 'Team Finder · Future',
        subtitle: 'Find teammates with complementary skills',
        onTap: _openTeamFinder,
      ),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SingleChildScrollView(
          child: Column(
            children: [
              ProfileHeader(
                name: profile.name,
                email: profile.email,
                university: profile.university,
                major: profile.major,
                onAvatarTap: _openEditProfile,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                child: Column(
                  children: [
                    InterestsSkillsCard(
                      skills: profile.combinedInterestsAndSkills,
                      onEdit: _openInterestsSkills,
                    ),
                    const SizedBox(height: 16),
                    ProfileMenuCard(items: menuItems),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
