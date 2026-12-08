import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Eligibility and requirements section of the Competition Detail screen
/// (spec §12).
///
/// Every requirement is rendered as provided; an empty list falls back to the
/// explicit `No eligibility requirements provided.` placeholder copy.
class EligibilitySection extends StatelessWidget {
  const EligibilitySection({super.key, required this.eligibility});

  /// Eligibility requirement texts; empty shows the placeholder copy.
  final List<String> eligibility;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Eligibility & requirements',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 10),
        if (eligibility.isEmpty)
          const Text(
            'No eligibility requirements provided.',
            style: TextStyle(fontSize: 13, color: AppColors.muted),
          )
        else
          for (var i = 0; i < eligibility.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _EligibilityRow(text: eligibility[i]),
          ],
      ],
    );
  }
}

/// Check-mark + text requirement row.
class _EligibilityRow extends StatelessWidget {
  const _EligibilityRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.check_circle_outline_rounded,
          size: 18,
          color: AppColors.success,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }
}
