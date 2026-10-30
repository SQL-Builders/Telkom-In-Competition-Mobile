import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/my_competitions/domain/competition_participation.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_poster.dart';
import 'package:app/features/my_competitions/presentation/widgets/status_badge.dart';
import 'package:flutter/material.dart';

/// Competition information header of the Update Status screen.
///
/// Shows the poster, category, title, year, and current status of the
/// participation being updated; every value comes from [participation], so the
/// header always matches the card the screen was opened from.
class CompetitionInformationCard extends StatelessWidget {
  const CompetitionInformationCard({super.key, required this.participation});

  /// Participation whose information is shown.
  final CompetitionParticipation participation;

  @override
  Widget build(BuildContext context) {
    final category = participation.category;
    final year = participation.year;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CompetitionPoster(posterUrl: participation.posterUrl, size: 72),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (category != null && category.isNotEmpty) ...[
                    Text(
                      category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  Text(
                    participation.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  if (year != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      '$year',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'Current Status',
                        style: TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                      StatusBadge(status: participation.status),
                    ],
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
