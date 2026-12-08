import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Warning shown under the status list of the Update Status screen.
///
/// Clarifies that choosing "Registered" only records the user's own claim and
/// does not confirm anything with the organizer.
class StatusDisclaimer extends StatelessWidget {
  const StatusDisclaimer({super.key});

  /// Disclaimer copy from the Update Status spec (exact wording).
  static const text =
      '"Registered" is a personal record and does not confirm registration with the organizer.';

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warningLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: AppColors.warning,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                height: 1.4,
                color: AppColors.warning,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
