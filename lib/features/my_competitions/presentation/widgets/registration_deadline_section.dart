import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/my_competitions/presentation/utils/my_competitions_formatters.dart';
import 'package:flutter/material.dart';

/// Registration deadline and time-remaining cards of the Competition Detail
/// screen (spec §6.6).
///
/// Both values derive from [deadline] at build time via the shared formatters:
/// a missing deadline renders `Date TBD` / `No deadline provided` rather than
/// a hardcoded string.
class RegistrationDeadlineSection extends StatelessWidget {
  const RegistrationDeadlineSection({super.key, this.deadline});

  /// Registration deadline; `null` renders the placeholder copy from the
  /// shared formatters.
  final DateTime? deadline;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Registration & deadline',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 12),
        _DeadlineInfoCard(
          icon: Icons.calendar_today_rounded,
          label: 'Registration deadline',
          value: formatCompetitionDate(deadline),
        ),
        const SizedBox(height: 12),
        _DeadlineInfoCard(
          icon: Icons.schedule_rounded,
          label: 'Time remaining',
          value: formatTimeRemaining(deadline, now: DateTime.now()),
        ),
      ],
    );
  }
}

/// White bordered info card with an icon box, a label and a value.
class _DeadlineInfoCard extends StatelessWidget {
  const _DeadlineInfoCard({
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
      child: Row(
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
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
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
