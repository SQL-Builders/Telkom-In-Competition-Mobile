import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Shown when the selected status has no competitions (PRD §12.2).
///
/// Explore stays reachable through the bottom navigation, so no action
/// button is rendered here.
class CompetitionEmptyState extends StatelessWidget {
  const CompetitionEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.emoji_events_outlined,
              size: 48,
              color: AppColors.muted,
            ),
            const SizedBox(height: 12),
            Text(
              'No competitions yet.',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Explore competitions to start your journey.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
