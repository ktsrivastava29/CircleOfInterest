import 'package:flutter/material.dart';

import '../utils/formatters.dart';

/// Calendar-style date tile: month over day number.
class DateBadge extends StatelessWidget {
  const DateBadge({super.key, required this.date, this.width = 52});

  final DateTime date;
  final double width;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            formatMonth(date),
            style: theme.textTheme.labelSmall?.copyWith(color: const Color(0xFFDC2626), letterSpacing: 0.8),
          ),
          Text(
            formatDayNumber(date),
            style: const TextStyle(
              color: Color(0xFF0F172A),
              fontSize: 22,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}
