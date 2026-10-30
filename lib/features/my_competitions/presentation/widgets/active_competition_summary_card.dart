import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/my_competitions/presentation/utils/my_competitions_formatters.dart';
import 'package:flutter/material.dart';

/// Highlights how many competitions are currently active (PRD §7.3/§11.3).
class ActiveCompetitionSummaryCard extends StatelessWidget {
  const ActiveCompetitionSummaryCard({super.key, required this.activeCount});

  /// Number of participations counted as active.
  final int activeCount;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.primary,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.textOnPrimary.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.emoji_events_rounded,
                color: AppColors.textOnPrimary,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    activeCompetitionsLabel(activeCount),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textOnPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Keep your competition journey on track.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: AppColors.textOnPrimary.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
