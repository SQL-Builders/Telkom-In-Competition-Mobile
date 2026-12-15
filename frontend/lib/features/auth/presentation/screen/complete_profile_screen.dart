import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/l10n/app_locale_provider.dart';
import 'package:app/core/services/auth_session_service.dart';
import 'package:app/features/my_competitions/presentation/providers/my_competitions_providers.dart';
import 'package:app/features/profile/presentation/providers/profile_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class CompleteProfileScreen extends ConsumerStatefulWidget {
  const CompleteProfileScreen({super.key});

  @override
  ConsumerState<CompleteProfileScreen> createState() =>
      _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends ConsumerState<CompleteProfileScreen> {
  static const _interestOptions = <String>[
    'UI/UX Design',
    'Programming',
    'Data Science',
    'Business',
    'Cybersecurity',
    'AI & Robotics',
  ];

  static const _skillOptions = <String>[
    'Flutter',
    'Figma',
    'Web Dev',
    'Python',
    'UI Design',
    'Data Analysis',
    'Pitching',
    'Product Management',
  ];

  final _majorCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  String _selectedCampus = 'Telkom University';
  final Set<String> _selectedInterests = {'Programming'};
  final Set<String> _selectedSkills = {'Flutter'};
  bool _saving = false;

  @override
  void dispose() {
    _majorCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _save({bool skip = false}) async {
    if (_saving) return;
    if (!skip && !_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      await ref.read(profileProvider.notifier).completeOnboardingProfile(
            university: _selectedCampus,
            major: skip ? '' : _majorCtrl.text,
            bio: skip ? '' : _bioCtrl.text,
            interests: _selectedInterests.toList(growable: false),
            skills: _selectedSkills.toList(growable: false),
          );
      if (mounted) {
        context.go('/home');
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to save profile. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(appLocaleProvider);
    final campusesAsync = ref.watch(campusesProvider);
    final campuses = campusesAsync.maybeWhen(
      data: (list) => list.isNotEmpty
          ? list
          : const ['Kampus Bandung', 'Kampus Jakarta', 'Kampus Surabaya', 'Kampus Purwokerto'],
      orElse: () => const ['Kampus Bandung', 'Kampus Jakarta', 'Kampus Surabaya', 'Kampus Purwokerto'],
    );
    if (!campuses.contains(_selectedCampus)) {
      _selectedCampus = campuses.first;
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          AppStrings.t(lang, 'onboard.title'),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => _save(skip: true),
            child: Text(
              AppStrings.t(lang, 'onboard.skip_btn'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  AppStrings.t(lang, 'onboard.subtitle'),
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<String>(
                  initialValue: _selectedCampus,
                  decoration: InputDecoration(
                    labelText: AppStrings.t(lang, 'onboard.campus'),
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: campuses
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: _saving
                      ? null
                      : (v) {
                          if (v != null) setState(() => _selectedCampus = v);
                        },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _majorCtrl,
                  maxLength: 100,
                  decoration: InputDecoration(
                    labelText: AppStrings.t(lang, 'onboard.major'),
                    hintText: AppStrings.t(lang, 'onboard.major_hint'),
                    counterText: '',
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Study program is required'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _bioCtrl,
                  maxLines: 2,
                  maxLength: 120,
                  decoration: InputDecoration(
                    labelText: AppStrings.t(lang, 'onboard.bio'),
                    hintText: AppStrings.t(lang, 'onboard.bio_hint'),
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  AppStrings.t(lang, 'onboard.interests'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final item in _interestOptions)
                      FilterChip(
                        label: Text(item),
                        selected: _selectedInterests.contains(item),
                        selectedColor: AppColors.primaryLight,
                        checkmarkColor: AppColors.primary,
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _selectedInterests.add(item);
                            } else if (_selectedInterests.length > 1) {
                              _selectedInterests.remove(item);
                            }
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  AppStrings.t(lang, 'onboard.skills'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final skill in _skillOptions)
                      FilterChip(
                        label: Text(skill),
                        selected: _selectedSkills.contains(skill),
                        selectedColor: AppColors.primaryLight,
                        checkmarkColor: AppColors.primary,
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _selectedSkills.add(skill);
                            } else if (_selectedSkills.length > 1) {
                              _selectedSkills.remove(skill);
                            }
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 26),
                FilledButton(
                  onPressed: _saving ? null : () => _save(skip: false),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          AppStrings.t(lang, 'onboard.save_btn'),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
