import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/avatar_stack.dart';
import '../../core/widgets/date_badge.dart';
import '../../core/widgets/status_pill.dart';
import '../../data/models/circle_event.dart';

/// Shared status text for an event relative to the current user.
({String label, Color color, IconData icon})? eventStatus(
  CircleEvent event, {
  required bool joined,
  required bool hosted,
  required ColorScheme scheme,
}) {
  if (hosted) return (label: 'Hosting', color: AppColors.brand, icon: Icons.star_rounded);
  if (joined) return (label: 'Going', color: AppColors.success, icon: Icons.check_circle_rounded);
  if (event.isFull) return (label: 'Full', color: scheme.onSurfaceVariant, icon: Icons.block_rounded);
  return null;
}

/// Vertical card used on wide layouts.
class EventCard extends StatelessWidget {
  const EventCard({
    super.key,
    required this.event,
    required this.joined,
    required this.hosted,
    required this.onTap,
  });

  final CircleEvent event;
  final bool joined;
  final bool hosted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final cat = event.category;
    final status = eventStatus(event, joined: joined, hosted: hosted, scheme: scheme);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 112,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: DecoratedBox(decoration: BoxDecoration(gradient: AppGradients.forColor(cat.color))),
                  ),
                  Positioned(
                    right: -10,
                    top: -10,
                    child: Icon(cat.icon, size: 110, color: Colors.white.withValues(alpha: 0.14)),
                  ),
                  Positioned(
                    left: 16,
                    bottom: 14,
                    child: DateBadge(date: event.startsAt),
                  ),
                  Positioned(
                    right: 12,
                    top: 12,
                    child: _PrivacyChip(isPrivate: event.privacy == EventPrivacy.private),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cat.label.toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(color: cat.color),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      event.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(height: 1.25),
                    ),
                    const SizedBox(height: 10),
                    _Meta(icon: Icons.schedule_rounded, text: formatWhen(event.startsAt)),
                    const SizedBox(height: 4),
                    _Meta(icon: Icons.place_outlined, text: event.location),
                    const Spacer(),
                    Row(
                      children: [
                        AvatarStack(names: event.attendees.values.toList()),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${event.attendees.length}/${event.capacity} going',
                            style: theme.textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (status != null)
                          StatusPill(label: status.label, color: status.color, icon: status.icon),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Horizontal row card used on phones.
class EventRow extends StatelessWidget {
  const EventRow({
    super.key,
    required this.event,
    required this.joined,
    required this.hosted,
    required this.onTap,
  });

  final CircleEvent event;
  final bool joined;
  final bool hosted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final cat = event.category;
    final status = eventStatus(event, joined: joined, hosted: hosted, scheme: scheme);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 92,
                decoration: BoxDecoration(gradient: AppGradients.forColor(cat.color)),
                child: Stack(
                  children: [
                    Positioned(
                      right: -14,
                      top: -14,
                      child: Icon(cat.icon, size: 80, color: Colors.white.withValues(alpha: 0.14)),
                    ),
                    Center(child: DateBadge(date: event.startsAt, width: 54)),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              cat.label.toUpperCase(),
                              style: theme.textTheme.labelSmall?.copyWith(color: cat.color),
                            ),
                          ),
                          if (event.privacy == EventPrivacy.private)
                            Icon(Icons.lock_outline_rounded, size: 14, color: scheme.onSurfaceVariant),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        event.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(height: 1.2),
                      ),
                      const SizedBox(height: 6),
                      _Meta(icon: Icons.schedule_rounded, text: formatTime(event.startsAt)),
                      const SizedBox(height: 3),
                      _Meta(icon: Icons.place_outlined, text: event.location),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          AvatarStack(names: event.attendees.values.toList(), radius: 11),
                          const SizedBox(width: 6),
                          Text(
                            '${event.attendees.length}/${event.capacity}',
                            style: theme.textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                          const Spacer(),
                          if (status != null)
                            StatusPill(label: status.label, color: status.color, icon: status.icon),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 14, color: scheme.onSurfaceVariant),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

class _PrivacyChip extends StatelessWidget {
  const _PrivacyChip({required this.isPrivate});

  final bool isPrivate;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(isPrivate ? Icons.lock_rounded : Icons.public_rounded, size: 12, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            isPrivate ? 'Invite only' : 'Public',
            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
