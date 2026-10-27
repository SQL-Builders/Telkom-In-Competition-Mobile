import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/my_competitions/domain/competition_participation.dart';
import 'package:flutter/material.dart';

/// Bottom sheet listing every selectable participation status.
///
/// PROVISIONAL: PRD v1.0 leaves open whether Update Status opens a dialog,
/// bottom sheet, or page (§20 Q5) and which status transitions are allowed
/// (§20 Q6); this sheet will be aligned with the future Update Competition
/// Status PRD once those rules are confirmed (PRD §9.9).
class UpdateStatusSheet extends StatelessWidget {
  const UpdateStatusSheet({super.key, required this.currentStatus});

  /// Status of the participation the sheet was opened for.
  final ParticipationStatus currentStatus;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Update Status',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          for (final status in ParticipationStatus.values)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(status.label),
              trailing: status == currentStatus
                  ? const Icon(Icons.check_rounded, color: AppColors.primary)
                  : null,
              onTap: () => Navigator.of(context).pop(status),
            ),
        ],
      ),
    );
  }
}

/// Shows the provisional [UpdateStatusSheet] and resolves to the selected
/// status, or `null` when it is dismissed without a choice.
Future<ParticipationStatus?> showUpdateStatusSheet(
  BuildContext context, {
  required ParticipationStatus currentStatus,
}) {
  return showModalBottomSheet<ParticipationStatus>(
    context: context,
    builder: (context) => UpdateStatusSheet(currentStatus: currentStatus),
  );
}
