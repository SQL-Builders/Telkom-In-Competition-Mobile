import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/my_competitions/domain/competition_participation.dart';
import 'package:flutter/material.dart';

/// Status pill for participation cards (PRD §7.6.B/§11.2).
///
/// Split out of the shared card widget
/// (`explore/presentation/widgets/competition_card.dart`) so the Update Status
/// information card can show the current status with the same styling.
///
/// The color mapping is PROVISIONAL: it reuses the existing semantic tokens
/// until the final per-status palette is confirmed by the design/Update
/// Status PRD.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  /// Status rendered by the pill.
  final ParticipationStatus status;

  @override
  Widget build(BuildContext context) {
    final (foreground, background) = switch (status) {
      ParticipationStatus.planned => (AppColors.info, AppColors.infoLight),
      ParticipationStatus.preparing => (
        AppColors.warning,
        AppColors.warningLight,
      ),
      ParticipationStatus.registered => (
        AppColors.primary,
        AppColors.primaryLight,
      ),
      ParticipationStatus.completed => (
        AppColors.success,
        AppColors.successLight,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        status.label,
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
