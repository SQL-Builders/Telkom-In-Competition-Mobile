import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Registration information section of the Competition Detail screen
/// (spec §18).
///
/// Every value is informational only: the registration link is displayed as
/// text (never opened) and missing data falls back to explicit placeholder
/// copy, so no fee, method, or URL is ever invented.
class RegistrationInformationSection extends StatelessWidget {
  const RegistrationInformationSection({
    super.key,
    this.registrationFee,
    this.registrationMethod,
    this.registrationUrl,
  });

  /// Registration fee as provided; `null` shows the placeholder copy.
  final String? registrationFee;

  /// Official registration method; `null` shows the placeholder copy and the
  /// prototype-data note.
  final String? registrationMethod;

  /// Official registration URL shown as display-only text; null/empty shows
  /// the placeholder copy.
  final String? registrationUrl;

  @override
  Widget build(BuildContext context) {
    final method = registrationMethod;
    final url = registrationUrl;
    final hasLink = url != null && url.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Registration information',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 12),
        _RegistrationInfoCard(
          icon: Icons.emoji_events_rounded,
          label: 'Registration fee',
          value: registrationFee ?? 'Not provided',
        ),
        const SizedBox(height: 12),
        _RegistrationInfoCard(
          icon: Icons.assignment_turned_in_rounded,
          label: 'Official registration method',
          value: method ?? 'Official registration method not provided',
          footer: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (method == null) ...[
                const SizedBox(height: 6),
                const Text(
                  'Registration instructions are not available in the prototype data.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              const Divider(height: 1, thickness: 1, color: AppColors.border),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.link_rounded,
                    size: 16,
                    color: AppColors.muted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      hasLink
                          ? url
                          : 'Official registration link not available.',
                      style: TextStyle(
                        fontSize: 12,
                        color: hasLink ? AppColors.info : AppColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// White bordered info card with an icon box, a label, a value and an
/// optional footer content block.
class _RegistrationInfoCard extends StatelessWidget {
  const _RegistrationInfoCard({
    required this.icon,
    required this.label,
    required this.value,
    this.footer,
  });

  final IconData icon;
  final String label;
  final String value;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 22, color: AppColors.primary),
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
                const SizedBox(height: 6),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                ?footer,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
