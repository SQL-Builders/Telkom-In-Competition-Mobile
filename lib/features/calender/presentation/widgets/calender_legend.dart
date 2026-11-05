
import 'package:flutter/material.dart';

class CalendarLegend extends StatelessWidget {
  const CalendarLegend({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 10,
      children: const [
        _LegendItem(
          color: Color(0xFFE31837),
          label: 'Deadline',
        ),
        _LegendItem(
          color: Color(0xFF3985E8),
          label: 'Starting',
        ),
        _LegendItem(
          color: Color(0xFF24A56A),
          label: 'Ongoing',
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
  });

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: Color(0xFF777B84),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}