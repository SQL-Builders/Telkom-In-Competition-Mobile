import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/my_competitions/presentation/utils/my_competitions_formatters.dart';
import 'package:flutter/material.dart';

/// Final submission and competition date rows of the Competition Detail
/// screen (spec §10).
///
/// Both values derive from the shared date formatter: missing dates render
/// the `Date TBD` placeholder instead of an invented date. Label and value
/// share the row width via `Expanded` and the value ellipsizes, so the rows
/// never overflow on small screens or at large text scales.
class CompetitionDateRows extends StatelessWidget {
  const CompetitionDateRows({
    super.key,
    this.finalSubmissionDate,
    this.competitionDate,
  });

  /// Final submission date; `null` renders `Date TBD`.
  final DateTime? finalSubmissionDate;

  /// Competition execution date; `null` renders `Date TBD`.
  final DateTime? competitionDate;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        children: [
          _DateRow(
            label: 'Final submission',
            value: formatCompetitionDate(finalSubmissionDate),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
          _DateRow(
            label: 'Competition date',
            value: formatCompetitionDate(competitionDate),
          ),
        ],
      ),
    );
  }
}

/// Label/date pair row separated by a divider inside the dates card.
class _DateRow extends StatelessWidget {
  const _DateRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
