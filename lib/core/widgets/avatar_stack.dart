import 'package:flutter/material.dart';

import 'initials_avatar.dart';

/// Overlapping avatars for a list of names, with a "+n" overflow bubble.
class AvatarStack extends StatelessWidget {
  const AvatarStack({super.key, required this.names, this.max = 3, this.radius = 13});

  final List<String> names;
  final int max;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final shown = names.take(max).toList();
    final extra = names.length - shown.length;
    final ring = Theme.of(context).colorScheme.surface;
    final step = radius * 1.4;
    final width = shown.isEmpty ? 0.0 : step * (shown.length - 1) + radius * 2 + (extra > 0 ? step : 0);

    return SizedBox(
      width: width,
      height: radius * 2 + 4,
      child: Stack(
        children: [
          for (var i = 0; i < shown.length; i++)
            Positioned(
              left: i * step,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(color: ring, shape: BoxShape.circle),
                child: InitialsAvatar(name: shown[i], radius: radius),
              ),
            ),
          if (extra > 0)
            Positioned(
              left: shown.length * step,
              child: Container(
                width: radius * 2 + 4,
                height: radius * 2 + 4,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: ring, shape: BoxShape.circle),
                child: Container(
                  width: radius * 2,
                  height: radius * 2,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '+$extra',
                    style: TextStyle(
                      fontSize: radius * 0.75,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
