import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Registration information section of the Competition Detail screen
/// (spec §18).
///
/// Every value is informational only: the registration link is displayed as
/// text (never opened) and missing data falls back to explicit placeholder
/// copy, so no fee, method, or URL is ever invented. Compact v3: a 16/w800
/// heading, a half-width fee card, a full-width text-only method card, and a
/// standalone info caption below.
class RegistrationInformationSection extends StatelessWidget {
  const RegistrationInformationSection({
    super.key,
    this.registrationFee,
    this.registrationMethod,
    this.registrationUrl,
  });

  /// Registration fee as provided; `null` shows the placeholder copy.
  final String? registrationFee;

  /// Official registration method; `null` or empty shows the placeholder copy
  /// and the prototype-data note.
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
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              flex: 1,
              child: _RegistrationFeeCard(fee: registrationFee),
            ),
            const SizedBox(width: 10),
            const Expanded(flex: 1, child: SizedBox.shrink()),
          ],
        ),
        const SizedBox(height: 10),
        _RegistrationMethodCard(method: method),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(
                Icons.info_outline_rounded,
                size: 15,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                hasLink ? url : 'Official registration link not available.',
                style: TextStyle(
                  fontSize: 12,
                  color: hasLink ? AppColors.info : AppColors.muted,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Half-width white card with the compact icon box and the registration fee.
class _RegistrationFeeCard extends StatelessWidget {
  const _RegistrationFeeCard({required this.fee});

  final String? fee;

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
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.emoji_events_outlined,
              size: 18,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Registration fee',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  fee ?? 'Not provided',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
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

/// Full-width white card showing the registration method as plain text (no
/// icon box and no label), plus the prototype-data note when it is missing.
class _RegistrationMethodCard extends StatelessWidget {
  const _RegistrationMethodCard({required this.method});

  final String? method;

  @override
  Widget build(BuildContext context) {
    final method = this.method;
    final providedMethod = (method != null && method.isNotEmpty)
        ? method
        : null;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            providedMethod ?? 'Official registration method not provided',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          if (providedMethod == null) ...[
            const SizedBox(height: 6),
            const Text(
              'Registration instructions are not available in the prototype data.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
