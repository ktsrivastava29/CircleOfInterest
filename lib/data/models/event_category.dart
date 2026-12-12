import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

enum EventCategory {
  bookClub('Book Club', Icons.menu_book_rounded, AppColors.amber),
  workshop('Workshop', Icons.build_rounded, AppColors.coral),
  study('Study Group', Icons.school_rounded, AppColors.sky),
  art('Art & Craft', Icons.palette_rounded, AppColors.rose),
  tech('Tech', Icons.memory_rounded, AppColors.seed),
  outdoor('Outdoor', Icons.hiking_rounded, AppColors.forest),
  music('Music', Icons.music_note_rounded, AppColors.teal),
  sports('Sports', Icons.sports_soccer_rounded, AppColors.lilac);

  const EventCategory(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;
}
