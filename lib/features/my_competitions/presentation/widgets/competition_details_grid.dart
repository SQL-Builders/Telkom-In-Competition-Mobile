import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/my_competitions/domain/competition_participation.dart';
import 'package:flutter/material.dart';

/// Mode / format / team size cards of the Competition Detail screen
/// (spec §6.4).
///
/// Unknown values render the neutral `N/A` placeholder; an individual format
/// without an explicit team size shows `Individual` instead.
class CompetitionDetailsGrid extends StatelessWidget {
  const CompetitionDetailsGrid({
    super.key,
    this.mode,
    this.format,
    this.teamSize,
  });

  /// Execution mode; `null` renders the neutral `N/A` value.
  final CompetitionMode? mode;

  /// Individual or team format; `null` renders the neutral `N/A` value.
  final CompetitionFormat? format;

  /// Team size as provided; `null` falls back to `Individual` for individual
  /// formats and `N/A` otherwise.
  final String? teamSize;

  @override
  Widget build(BuildContext context) {
    final mode = this.mode;
    final format = this.format;
    final teamSize = this.teamSize;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _DetailCard(
                icon: switch (mode) {
                  CompetitionMode.online => Icons.language_rounded,
                  CompetitionMode.offline => Icons.location_on_rounded,
                  CompetitionMode.hybrid => Icons.apartment_rounded,
                  null => Icons.tune_rounded,
                },
                label: 'Mode',
                value: mode?.label ?? 'N/A',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _DetailCard(
                icon: switch (format) {
                  CompetitionFormat.individual => Icons.person_rounded,
                  CompetitionFormat.team => Icons.groups_rounded,
                  null => Icons.tune_rounded,
                },
                label: 'Format',
                value: format?.label ?? 'N/A',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _DetailCard(
          icon: Icons.group_rounded,
          label: 'Team size',
          value:
              teamSize ??
              (format == CompetitionFormat.individual ? 'Individual' : 'N/A'),
        ),
      ],
    );
  }
}

/// White bordered card with an icon box, a small label and a value.
class _DetailCard extends StatelessWidget {
  const _DetailCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: AppColors.primary),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}
