import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Title heading and organizer line of the Competition Detail screen
/// (spec §6.3).
///
/// The "Organized by" line is hidden when no organizer is provided; the
/// title is always rendered.
class CompetitionOrganizerSection extends StatelessWidget {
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
  Widget build(BuildContext context) {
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
                const TextSpan(
                  text: 'Organized by ',
                  style: TextStyle(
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
