import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/l10n/app_locale_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Title heading and organizer line of the Competition Detail screen
/// (spec §6.3).
class CompetitionOrganizerSection extends ConsumerWidget {
  const CompetitionOrganizerSection({
    super.key,
    required this.title,
    this.organizer,
  });

  /// Competition title shown as the section heading.
  final String title;

  /// Organizer name; the line is hidden when null/empty.
  final String? organizer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(appLocaleProvider);
    final organizer = this.organizer;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 6),
        if (organizer != null && organizer.isNotEmpty)
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: AppStrings.t(lang, 'cd.organized_by'),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                TextSpan(
                  text: organizer,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
