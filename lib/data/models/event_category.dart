import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

enum EventCategory {
  bookClub('Book Club', Icons.menu_book_rounded, CategoryColors.bookClub),
  workshop('Workshop', Icons.handyman_rounded, CategoryColors.workshop),
  study('Study Group', Icons.school_rounded, CategoryColors.study),
  art('Art & Craft', Icons.palette_rounded, CategoryColors.art),
  tech('Tech', Icons.memory_rounded, CategoryColors.tech),
  outdoor('Outdoor', Icons.hiking_rounded, CategoryColors.outdoor),
  music('Music', Icons.music_note_rounded, CategoryColors.music),
  sports('Sports', Icons.sports_soccer_rounded, CategoryColors.sports);

  const EventCategory(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;
}
