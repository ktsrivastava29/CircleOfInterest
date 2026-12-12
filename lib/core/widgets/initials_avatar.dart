import 'package:flutter/material.dart';

import '../utils/formatters.dart';

/// Circular avatar with initials on a stable, name-derived color.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({super.key, required this.name, this.radius = 20});

  final String name;
  final double radius;

  static const _palette = [
    Color(0xFF4F46E5),
    Color(0xFF0E7490),
    Color(0xFFBE185D),
    Color(0xFFB45309),
    Color(0xFF047857),
    Color(0xFF6D28D9),
    Color(0xFF1D4ED8),
    Color(0xFFC2410C),
  ];

  @override
  Widget build(BuildContext context) {
    final color = _palette[name.codeUnits.fold(0, (a, b) => a + b) % _palette.length];
    return CircleAvatar(
      radius: radius,
      backgroundColor: color,
      child: Text(
        initialsOf(name),
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: radius * 0.72,
        ),
      ),
    );
  }
}
