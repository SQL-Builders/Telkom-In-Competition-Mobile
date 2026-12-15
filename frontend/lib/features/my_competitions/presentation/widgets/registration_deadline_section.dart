import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/l10n/app_locale_provider.dart';
import 'package:app/features/my_competitions/presentation/utils/my_competitions_formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Registration deadline and time-remaining cards of the Competition Detail
/// screen (spec §6.6).
class RegistrationDeadlineSection extends ConsumerWidget {
  const RegistrationDeadlineSection({super.key, this.deadline});

  /// Registration deadline; `null` renders the placeholder copy from the
  /// shared formatters.
  final DateTime? deadline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(appLocaleProvider);
    final rawRemaining = formatTimeRemaining(deadline, now: DateTime.now());
    final localizedRemaining = lang == AppLanguage.id
        ? rawRemaining
            .replaceAll(' days left', ' hari lagi')
            .replaceAll(' day left', ' hari lagi')
            .replaceAll('Registration closed', 'Pendaftaran ditutup')
            .replaceAll('No deadline provided', 'Belum ada tenggat')
            .replaceAll('Ends today', 'Berakhir hari ini')
        : rawRemaining;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.t(lang, 'cd.reg_deadline_section'),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _DeadlineInfoCard(
                  icon: Icons.calendar_today_rounded,
                  label: AppStrings.t(lang, 'cd.reg_deadline'),
                  value: formatCompetitionDate(deadline),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DeadlineInfoCard(
                  icon: Icons.schedule_rounded,
                  label: AppStrings.t(lang, 'cd.time_remaining'),
                  value: localizedRemaining,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// White bordered info card with a leading icon box, a label and a value.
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
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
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
