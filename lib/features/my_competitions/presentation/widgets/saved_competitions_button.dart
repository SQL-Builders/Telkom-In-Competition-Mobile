import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Saved competitions entry of the Competition Detail screen (spec §16).
///
/// Compact v3: a centered link row (leading red chevron + red label) instead
/// of a card. Tapping only forwards through [onTap]; the screen owns the
/// feedback since the saved-competitions list is not part of the MVP.
class SavedCompetitionsButton extends StatelessWidget {
  const SavedCompetitionsButton({super.key, required this.onTap});

  /// Called when the row is tapped.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.max,
          children: [
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.primary,
            ),
            const SizedBox(width: 4),
            const Flexible(
              child: Text(
                'View Saved Competitions',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
