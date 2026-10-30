import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Total prize pool card of the Competition Detail screen (spec §6.5).
///
/// Only values provided by the data are rendered; unannounced prize details
/// fall back to explicit placeholder copy so no amount is ever invented. The
/// card is highlighted with a thin pink accent border (spec §8). The layout
/// matches the DETAIL LOMBA reference: icon box beside the red label and the
/// value, with the description spanning the full card width underneath.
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
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.emoji_events_rounded,
                  size: 20,
                  color: AppColors.textOnPrimary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Prize Pool',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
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
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            prizeDescription ??
                'Award breakdown has not been provided by the organizer.',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
