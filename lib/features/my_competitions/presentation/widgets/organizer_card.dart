import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Organizer section of the Competition Detail screen (spec §17).
///
/// Missing organizer data falls back to explicit placeholder copy, and a logo
/// URL that is absent or fails to load renders a neutral icon placeholder, so
/// no organizer detail is ever invented.
class OrganizerCard extends StatelessWidget {
  const OrganizerCard({
    super.key,
    this.organizerName,
    this.organizerLogoUrl,
    this.organizerDescription,
  });

  /// Organizer name; the name line is hidden when null/empty.
  final String? organizerName;

  /// Organizer logo URL; null/empty or a load failure shows the placeholder.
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
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: logoUrl == null || logoUrl.isEmpty
                      ? const _OrganizerLogoPlaceholder()
                      : Image.network(
                          logoUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const _OrganizerLogoPlaceholder(),
                          loadingBuilder: (context, child, loadingProgress) =>
                              loadingProgress == null
                              ? child
                              : const _OrganizerLogoPlaceholder(),
                        ),
                ),
              ),
              const SizedBox(width: 12),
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

/// Neutral 48x48 logo placeholder used when no image can be shown.
class _OrganizerLogoPlaceholder extends StatelessWidget {
  const _OrganizerLogoPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.surfaceSecondary,
      child: Center(
        child: Icon(Icons.business_rounded, size: 22, color: AppColors.muted),
      ),
    );
  }
}
