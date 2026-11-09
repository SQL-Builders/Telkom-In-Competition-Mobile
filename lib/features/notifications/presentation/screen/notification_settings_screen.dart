import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  bool _deadlines = true;
  bool _relevant = true;
  bool _updates = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _SettingsHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 25, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _SettingsSectionLabel('IN-APP PREFERENCES'),
                    const SizedBox(height: 10),
                    _PreferencesCard(
                      preferences: [
                        _Preference(
                          icon: Icons.access_time_outlined,
                          title: 'Deadline reminders',
                          description:
                              'Reminders for saved and managed\ncompetitions.',
                          value: _deadlines,
                          onChanged: (value) =>
                              setState(() => _deadlines = value),
                        ),
                        _Preference(
                          icon: Icons.auto_awesome,
                          title: 'Relevant competitions',
                          description:
                              'Recommendations based on your\ninterests.',
                          value: _relevant,
                          onChanged: (value) =>
                              setState(() => _relevant = value),
                        ),
                        _Preference(
                          icon: Icons.emoji_events_outlined,
                          title: 'Competition updates',
                          description: 'Schedule and organizer\nannouncements.',
                          value: _updates,
                          onChanged: (value) =>
                              setState(() => _updates = value),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    const _SettingsSectionLabel('DEVICE PERMISSION'),
                    const SizedBox(height: 10),
                    const _PermissionCard(),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 47,
                      child: FilledButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Preferences saved')),
                          );
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFD60935),
                          elevation: 0,
                          shadowColor: AppColors.primary.withValues(
                            alpha: 0.35,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        child: const Text('Save Preferences'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 14),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Back',
            child: Material(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
                side: const BorderSide(color: AppColors.borderStrong),
              ),
              child: InkWell(
                onTap: () => context.pop(),
                borderRadius: BorderRadius.circular(11),
                child: const SizedBox(
                  width: 38,
                  height: 38,
                  child: Icon(Icons.chevron_left, size: 24),
                ),
              ),
            ),
          ),
          const SizedBox(width: 15),
          const Expanded(
            child: Text(
              'Notification Settings',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PreferencesCard extends StatelessWidget {
  const _PreferencesCard({required this.preferences});

  final List<_Preference> preferences;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < preferences.length; i++) ...[
            _PreferenceRow(preference: preferences[i]),
            if (i < preferences.length - 1)
              const Divider(height: 1, indent: 12, endIndent: 12),
          ],
        ],
      ),
    );
  }
}

class _Preference {
  const _Preference({
    required this.icon,
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool value;
  final ValueChanged<bool> onChanged;
}

class _PreferenceRow extends StatelessWidget {
  const _PreferenceRow({required this.preference});

  final _Preference preference;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 83,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            Container(
              width: 39,
              height: 39,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(preference.icon, color: AppColors.primary, size: 19),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    preference.title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF292C34),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    preference.description,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.35,
                      color: Color(0xFF8C95A4),
                    ),
                  ),
                ],
              ),
            ),
            Switch(
              value: preference.value,
              onChanged: preference.onChanged,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ],
        ),
      ),
    );
  }
}

class _PermissionCard extends StatelessWidget {
  const _PermissionCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 84,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.notifications_none,
            color: AppColors.textSecondary,
            size: 22,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'System notifications',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF292C34),
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Permission is controlled by your device,\nseparately from preferences above.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: Color(0xFF8C95A4),
                  ),
                ),
              ],
            ),
          ),
          const Text(
            'Allowed',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.success,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsSectionLabel extends StatelessWidget {
  const _SettingsSectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 1,
        color: AppColors.muted,
      ),
    );
  }
}
