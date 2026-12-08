import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/my_competitions/domain/competition_participation.dart';
import 'package:flutter/material.dart';

/// Selectable status option of the Update Status screen.
///
/// The whole card is tappable and the trailing radio is a bare
/// [Radio] managed by the ancestor `RadioGroup` (Flutter 3.32+ API).
class StatusSelectionCard extends StatelessWidget {
  const StatusSelectionCard({
    super.key,
    required this.status,
    required this.selected,
    this.onSelected,
  });

  /// Status represented by this card.
  final ParticipationStatus status;

  /// Whether this card is the current selection.
  final bool selected;

  /// Called when the card is tapped; `null` disables selection.
  final VoidCallback? onSelected;

  /// Description copy shown under each status label.
  static const Map<ParticipationStatus, String> descriptions = {
    ParticipationStatus.planned: "I'm considering this competition.",
    ParticipationStatus.preparing: "I'm currently working on my entry.",
    ParticipationStatus.registered: "I have submitted registration myself.",
    ParticipationStatus.completed: "My participation has finished.",
  };

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onSelected,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Nudged up so the radio circle sits on the title line rather
              // than at the vertical center of the (taller) tap target box.
              Transform.translate(
                offset: const Offset(0, -6),
                child: Radio<ParticipationStatus>(
                  value: status,
                  fillColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? AppColors.primary
                        : AppColors.borderStrong,
                  ),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      status.label,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      descriptions[status]!,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
