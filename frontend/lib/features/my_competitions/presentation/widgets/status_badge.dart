import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/l10n/app_locale_provider.dart';
import 'package:app/features/my_competitions/domain/competition_participation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Status pill for participation cards (PRD §7.6.B/§11.2).
class StatusBadge extends ConsumerWidget {
  const StatusBadge({super.key, required this.status});

  /// Status rendered by the pill.
  final ParticipationStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(appLocaleProvider);
    final (foreground, background, label) = switch (status) {
      ParticipationStatus.planned => (
        AppColors.info,
        AppColors.infoLight,
        AppStrings.t(lang, 'status.planned'),
      ),
      ParticipationStatus.preparing => (
        AppColors.warning,
        AppColors.warningLight,
        AppStrings.t(lang, 'status.preparing'),
      ),
      ParticipationStatus.registered => (
        AppColors.primary,
        AppColors.primaryLight,
        AppStrings.t(lang, 'status.registered'),
      ),
      ParticipationStatus.completed => (
        AppColors.success,
        AppColors.successLight,
        AppStrings.t(lang, 'status.completed'),
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }
}
