import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Organizer section of the Competition Detail screen (spec §17).
///
/// Missing organizer data falls back to explicit placeholder copy, and a logo
/// URL that is absent or fails to load renders the plain red institution icon,
/// so no organizer detail is ever invented. Compact v3: a 16/w800 heading over
/// the 12-padded bordered card.
class OrganizerCard extends StatelessWidget {
  const OrganizerCard({
    super.key,
    this.organizerName,
    this.organizerLogoUrl,
    this.organizerDescription,
  });

  /// Organizer name; the name line is hidden when null/empty.
  final String? organizerName;

  /// Organizer logo URL; null/empty or a load failure shows the plain icon.
  final String? organizerLogoUrl;

  /// Organizer description; `null` shows the placeholder copy.
  final String? organizerDescription;

  @override
  Widget build(BuildContext context) {
    final name = organizerName;
    final logoUrl = organizerLogoUrl;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Organizer',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (logoUrl == null || logoUrl.isEmpty)
                const Icon(
                  Icons.account_balance_rounded,
                  size: 26,
                  color: AppColors.primary,
                )
              else
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Image.network(
                      logoUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.account_balance_rounded,
                        size: 26,
                        color: AppColors.primary,
                      ),
                      loadingBuilder: (context, child, loadingProgress) =>
                          loadingProgress == null
                          ? child
                          : const Icon(
                              Icons.account_balance_rounded,
                              size: 26,
                              color: AppColors.primary,
                            ),
                    ),
                  ),
                ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (name != null && name.isNotEmpty) ...[
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                    Text(
                      organizerDescription ?? 'Organizer details will be provided with the competition data source.',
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
        ),
      ],
    );
  }
}
