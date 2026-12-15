import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/my_competitions/domain/competition_participation.dart';
import 'package:flutter/material.dart';

/// Bottom action bar of the Competition Detail screen (spec §11).
///
/// Mirrors the Update Status bar so both full-screen flows keep the same
/// pinned-bottom layout (the screen is pushed above the shell, so these
/// actions are never covered by the bottom navigation).
///
/// The registration button is informational only (spec §11.2): no fake
/// registration flow exists in the app, so it stays disabled in both states
/// while the disabled-style override keeps it looking red.
class CompetitionBottomActions extends StatelessWidget {
  const CompetitionBottomActions({
    super.key,
    required this.registrationStatus,
    required this.onManageStatus,
    this.onRegister,
    this.manageLabel = 'Manage Status',
  });

  /// Organizer-provided registration status shown on the right button.
  final RegistrationStatus registrationStatus;

  /// Called when Manage Status / Track Competition is tapped; always enabled.
  final VoidCallback onManageStatus;

  /// Called when Registration Open is tapped.
  final VoidCallback? onRegister;

  /// Label of the left action button.
  final String manageLabel;

  @override
  Widget build(BuildContext context) {
    final isOpen = registrationStatus == RegistrationStatus.open;
    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: OutlinedButton(
                onPressed: onManageStatus,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 14,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: Text(manageLabel),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: FilledButton(
                onPressed: isOpen ? onRegister : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textOnPrimary,
                  disabledBackgroundColor: AppColors.primary,
                  disabledForegroundColor: AppColors.textOnPrimary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 14,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: Text(
                  isOpen ? 'Registration Open' : 'Registration Closed',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
