import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/profile_provider.dart';

class _InterestOption {
  const _InterestOption({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

class InterestsSkillsScreen extends ConsumerStatefulWidget {
  const InterestsSkillsScreen({super.key});

  @override
  ConsumerState<InterestsSkillsScreen> createState() =>
      _InterestsSkillsScreenState();
}

class _InterestsSkillsScreenState extends ConsumerState<InterestsSkillsScreen> {
  static const List<_InterestOption> _interestOptions = [
    _InterestOption(
      label: 'UI/UX Design',
      icon: Icons.auto_awesome_outlined,
    ),
    _InterestOption(
      label: 'Programming',
      icon: Icons.grid_view_outlined,
    ),
    _InterestOption(
      label: 'Business',
      icon: Icons.workspace_premium_outlined,
    ),
    _InterestOption(
      label: 'Data Science',
      icon: Icons.swap_vert_rounded,
    ),
  ];

  static const List<String> _defaultSkillOptions = [
    'Figma',
    'User Research',
    'Prototyping',
    'Flutter',
    'React',
    'Python',
    'Data Analysis',
    'Public Speaking',
    'Business Strategy',
  ];

  final TextEditingController _searchController = TextEditingController();

  late List<String> _selectedInterests;
  late List<String> _selectedSkills;
  late List<String> _availableSkills;

  String _searchQuery = '';
  bool _isSaving = false;
  bool _showSavedBanner = false;
  String? _interestError;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(profileProvider);
    _selectedInterests = List<String>.from(profile.interests);
    _selectedSkills = List<String>.from(profile.skills);
    _availableSkills = [
      ..._defaultSkillOptions,
      for (final skill in profile.skills)
        if (!_defaultSkillOptions.contains(skill)) skill,
    ];
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _navigateBack() {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      context.pop();
    } else {
      Navigator.of(context).pop();
    }
  }

  void _toggleInterest(String label) {
    setState(() {
      if (_selectedInterests.contains(label)) {
        _selectedInterests.remove(label);
      } else {
        _selectedInterests.add(label);
      }
      _interestError = null;
      _showSavedBanner = false;
    });
  }

  void _toggleSkill(String label) {
    setState(() {
      if (_selectedSkills.contains(label)) {
        _selectedSkills.remove(label);
      } else {
        _selectedSkills.add(label);
      }
      _showSavedBanner = false;
    });
  }

  void _submitSkillSearch() {
    final raw = _searchController.text.trim();
    if (raw.isEmpty) return;

    final existing = _availableSkills.cast<String?>().firstWhere(
      (item) => item!.toLowerCase() == raw.toLowerCase(),
      orElse: () => null,
    );

    setState(() {
      final target = existing ?? raw;
      if (existing == null) {
        _availableSkills.add(target);
      }
      if (!_selectedSkills.contains(target)) {
        _selectedSkills.add(target);
      }
      _searchController.clear();
      _searchQuery = '';
      _showSavedBanner = false;
    });
  }

  Future<void> _savePreferences() async {
    if (_selectedInterests.isEmpty) {
      setState(() {
        _interestError = 'Please select at least one competition category.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _interestError = null;
    });

    try {
      await ref
          .read(profileProvider.notifier)
          .updateInterestsAndSkills(
            interests: _selectedInterests,
            skills: _selectedSkills,
          );
      if (!mounted) return;
      setState(() {
        _showSavedBanner = true;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to save preferences. Please try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final normalizedQuery = _searchQuery.trim().toLowerCase();
    final filteredSkills = normalizedQuery.isEmpty
        ? _availableSkills
        : _availableSkills
              .where((skill) => skill.toLowerCase().contains(normalizedQuery))
              .toList(growable: false);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFF7F8FA),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Center(
              child: InkWell(
                onTap: _navigateBack,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: const Icon(
                    Icons.chevron_left_rounded,
                    color: Color(0xFF1F242F),
                    size: 24,
                  ),
                ),
              ),
            ),
          ),
          centerTitle: true,
          title: const Text(
            'Interests & Skills',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1F242F),
              letterSpacing: -0.4,
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton(
                onPressed: _navigateBack,
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFD6183C),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                child: const Text(
                  'Skip',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Choose topics and skills that reflect you. These preferences help tailor competition recommendations.',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w400,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                if (_showSavedBanner) ...[
                  const SizedBox(height: 16),
                  const _PreferencesSavedBanner(),
                ],
                const SizedBox(height: 22),

                // Competition interests
                const Text(
                  'Competition interests',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1F242F),
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Select at least one category.',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 10,
                  children: [
                    for (final option in _interestOptions)
                      _InterestChip(
                        label: option.label,
                        icon: option.icon,
                        selected: _selectedInterests.contains(option.label),
                        onTap: () => _toggleInterest(option.label),
                      ),
                  ],
                ),
                if (_interestError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _interestError!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.error,
                    ),
                  ),
                ],
                const SizedBox(height: 24),

                // Skills
                const Text(
                  'Skills',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1F242F),
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Select the skills you want to use or develop.',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 14),
                _buildSkillSearchField(),
                const SizedBox(height: 14),
                if (filteredSkills.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'No matching skill found. Tap the arrow button to add "${_searchQuery.trim()}".',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.muted,
                      ),
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 10,
                    children: [
                      for (final skill in filteredSkills)
                        _SkillOptionChip(
                          label: skill,
                          selected: _selectedSkills.contains(skill),
                          onTap: () => _toggleSkill(skill),
                        ),
                    ],
                  ),
                const SizedBox(height: 28),

                // Save Preferences button
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFC4102E).withValues(alpha: 0.25),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _savePreferences,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFC4102E),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFFE5A4AF),
                      elevation: 0,
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Save Preferences',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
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

  Widget _buildSkillSearchField() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF141A26).withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.only(left: 14, right: 8, top: 4, bottom: 4),
      child: Row(
        children: [
          const Icon(
            Icons.search_rounded,
            size: 20,
            color: Color(0xFF9CA3AF),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.done,
              onChanged: (value) => setState(() => _searchQuery = value),
              onSubmitted: (_) => _submitSkillSearch(),
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF1F242F),
              ),
              decoration: const InputDecoration(
                hintText: 'Search skills...',
                hintStyle: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF9CA3AF),
                ),
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
          Material(
            color: const Color(0xFFFFF0F3),
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              onTap: _submitSkillSearch,
              borderRadius: BorderRadius.circular(10),
              child: const SizedBox(
                width: 36,
                height: 36,
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: Color(0xFFD6183C),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PreferencesSavedBanner extends StatelessWidget {
  const _PreferencesSavedBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.successLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.success.withValues(alpha: 0.25),
        ),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            Icons.check_circle_outline_rounded,
            color: AppColors.success,
            size: 20,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Preferences saved',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.success,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Your recommendations will use these selections.',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InterestChip extends StatelessWidget {
  const _InterestChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFFFF0F3) : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? const Color(0xFFF6B7C3)
                  : const Color(0xFFE5E7EB),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected
                    ? const Color(0xFFD6183C)
                    : const Color(0xFF4A5568),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected
                      ? const Color(0xFFD6183C)
                      : const Color(0xFF1F242F),
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 6),
                const Icon(
                  Icons.check_rounded,
                  size: 15,
                  color: Color(0xFFD6183C),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SkillOptionChip extends StatelessWidget {
  const _SkillOptionChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFFFF0F3) : Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? const Color(0xFFF6B7C3)
                  : const Color(0xFFE5E7EB),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected
                      ? const Color(0xFFD6183C)
                      : const Color(0xFF1F242F),
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 6),
                const Icon(
                  Icons.check_rounded,
                  size: 14,
                  color: Color(0xFFD6183C),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
