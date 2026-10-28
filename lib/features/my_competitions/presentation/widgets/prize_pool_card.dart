import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Total prize pool card of the Competition Detail screen (spec §6.5).
///
/// Only values provided by the data are rendered; unannounced prize details
/// fall back to explicit placeholder copy so no amount is ever invented. The
/// card is highlighted with a thin pink accent border (spec §8).
class PrizePoolCard extends StatelessWidget {
  const PrizePoolCard({super.key, this.prizePool, this.prizeDescription});

  /// Total prize pool as provided; `null` shows the placeholder copy.
  final String? prizePool;

  /// Award breakdown as provided; `null` shows the placeholder copy.
  final String? prizeDescription;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.emoji_events_rounded,
              size: 22,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Total Prize Pool',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  prizePool ?? 'Prize details not announced',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  prizeDescription ??
                      'Award breakdown has not been provided by the organizer.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.45,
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
