import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

class InterestsSkillsCard extends StatefulWidget {
  const InterestsSkillsCard({
    super.key,
    required this.skills,
    this.initialVisibleCount = 3,
  });

  final List<String> skills;
  final int initialVisibleCount;

  @override
  State<InterestsSkillsCard> createState() => _InterestsSkillsCardState();
}

class _InterestsSkillsCardState extends State<InterestsSkillsCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final hasOverflow = widget.skills.length > widget.initialVisibleCount;
    final visibleSkills = _expanded || !hasOverflow
        ? widget.skills
        : widget.skills.take(widget.initialVisibleCount).toList();
    final hiddenCount = widget.skills.length - widget.initialVisibleCount;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFF0F1F4), width: 1.0),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF141A26).withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Interests & skills',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1F242F),
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final skill in visibleSkills) _SkillChip(label: skill),
              if (hasOverflow)
                _OverflowChip(
                  label: _expanded ? 'Show less' : '+$hiddenCount more',
                  onTap: () => setState(() => _expanded = !_expanded),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SkillChip extends StatelessWidget {
  const _SkillChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0F3),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: Color(0xFFD6183C),
          height: 1.2,
        ),
      ),
    );
  }
}

class _OverflowChip extends StatelessWidget {
  const _OverflowChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF1F4F8),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF4A5568),
              height: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}
