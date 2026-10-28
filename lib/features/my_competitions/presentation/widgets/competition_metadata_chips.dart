import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/my_competitions/domain/competition_participation.dart';
import 'package:app/features/my_competitions/presentation/widgets/status_badge.dart';
import 'package:flutter/material.dart';

/// Metadata pills of the Competition Detail screen (spec §6.2).
///
/// The registration status of the competition and the personal participation
/// status are deliberately separate pills: they are different concepts and
/// are never merged into a single chip.
class CompetitionMetadataChips extends StatelessWidget {
  const CompetitionMetadataChips({
    super.key,
    this.category,
    this.level,
    required this.registrationStatus,
    required this.personalStatus,
  });

  /// Competition category; the chip is hidden when null/empty.
  final String? category;

  /// Competition level (regional/national/international); hidden when null.
  final CompetitionLevel? level;

  /// Organizer-provided registration status of the competition itself.
  final RegistrationStatus registrationStatus;

  /// The signed-in user's own participation status.
  final ParticipationStatus personalStatus;

  @override
  Widget build(BuildContext context) {
    final category = this.category;
    final level = this.level;

    return Wrap(
      spacing: 10,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (category != null && category.isNotEmpty)
          _MetadataChip(
            label: category,
            background: AppColors.primaryLight,
            foreground: AppColors.primary,
          ),
        _MetadataChip(
          label: registrationStatus.label,
          background: registrationStatus == RegistrationStatus.open
              ? AppColors.successLight
              : AppColors.surfaceSecondary,
          foreground: registrationStatus == RegistrationStatus.open
              ? AppColors.success
              : AppColors.textSecondary,
        ),
        if (level != null)
          _MetadataChip(
            label: level.label,
            background: AppColors.primaryLight,
            foreground: AppColors.primary,
          ),
        StatusBadge(status: personalStatus),
      ],
    );
  }
}

/// Rounded metadata pill with a fixed background/foreground token pair.
class _MetadataChip extends StatelessWidget {
  const _MetadataChip({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }
}
