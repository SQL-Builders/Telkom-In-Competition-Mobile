import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// About-the-competition section of the Competition Detail screen (spec §11).
///
/// Only organizer-provided content is rendered; when every input is empty the
/// whole section collapses so the detail screen stays compact.
class AboutCompetitionSection extends StatelessWidget {
  const AboutCompetitionSection({
    super.key,
    this.description,
    this.theme,
    this.objectives = const [],
    this.fields = const [],
    this.deliverables = const [],
  });

  /// Free-form description paragraph; hidden when null/empty.
  final String? description;

  /// Theme / challenge statement; hidden when null/empty.
  final String? theme;

  /// Competition objectives rendered as a bullet list.
  final List<String> objectives;

  /// Competition fields / subthemes rendered as a bullet list.
  final List<String> fields;

  /// Required deliverables rendered as a bullet list.
  final List<String> deliverables;

  @override
  Widget build(BuildContext context) {
    final description = this.description;
    final theme = this.theme;
    final hasDescription = description != null && description.isNotEmpty;
    final hasTheme = theme != null && theme.isNotEmpty;
    if (!hasDescription &&
        !hasTheme &&
        objectives.isEmpty &&
        fields.isEmpty &&
        deliverables.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'About the competition',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        if (hasDescription) ...[
          const SizedBox(height: 12),
          Text(
            description,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
        if (hasTheme) ...[
          const SizedBox(height: 12),
          const Text('Theme / Challenge', style: _headingStyle),
          const SizedBox(height: 6),
          Text(
            theme,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
        if (objectives.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text('Objectives', style: _headingStyle),
          const SizedBox(height: 8),
          ..._bulletRows(objectives),
        ],
        if (fields.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text('Fields', style: _headingStyle),
          const SizedBox(height: 8),
          ..._bulletRows(fields),
        ],
        if (deliverables.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text('Required Deliverables', style: _headingStyle),
          const SizedBox(height: 8),
          ..._bulletRows(deliverables),
        ],
      ],
    );
  }

  /// Interleaves bullet rows of [items] with 8px vertical gaps.
  List<Widget> _bulletRows(List<String> items) {
    return [
      for (var i = 0; i < items.length; i++) ...[
        if (i > 0) const SizedBox(height: 8),
        _BulletRow(text: items[i]),
      ],
    ];
  }
}

/// Subsection heading shared by the bullet-list subsections.
const TextStyle _headingStyle = TextStyle(
  fontSize: 13,
  fontWeight: FontWeight.w700,
  color: AppColors.ink,
);

/// Dot + text bullet row of the about section.
class _BulletRow extends StatelessWidget {
  const _BulletRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 5,
          height: 5,
          margin: const EdgeInsets.only(top: 6),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }
}
