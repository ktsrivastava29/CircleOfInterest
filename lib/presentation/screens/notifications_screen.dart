import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/responsive/breakpoints.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/page_container.dart';
import '../../core/widgets/section_header.dart';
import '../../data/models/app_notification.dart';
import '../../logic/notifications/notifications_cubit.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.rail;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: PageContainer(
          child: BlocBuilder<NotificationsCubit, NotificationsState>(
            builder: (context, state) {
              final fresh = state.items.where((n) => !n.read).toList();
              final earlier = state.items.where((n) => n.read).toList();

              return CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(wide ? 28 : 20, 20, 20, 0),
                    sliver: SliverToBoxAdapter(
                      child: Row(
                        children: [
                          Expanded(child: Text('Alerts', style: theme.textTheme.headlineMedium)),
                          if (fresh.isNotEmpty)
                            TextButton.icon(
                              onPressed: () => context.read<NotificationsCubit>().markAllRead(),
                              icon: const Icon(Icons.done_all_rounded, size: 18),
                              label: const Text('Mark all read'),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (state.items.isEmpty)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyState(
                        icon: Icons.notifications_none_rounded,
                        title: 'All caught up',
                        message: 'RSVPs, cancellations and updates from your events show up here.',
                      ),
                    )
                  else ...[
                    if (fresh.isNotEmpty) ...[
                      _Group(title: 'New', items: fresh),
                    ],
                    if (earlier.isNotEmpty) ...[
                      _Group(title: 'Earlier', items: earlier),
                    ],
                  ],
                  const SliverToBoxAdapter(child: SizedBox(height: 100)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.items});

  final String title;
  final List<AppNotification> items;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      sliver: SliverMainAxisGroup(
        slivers: [
          SliverToBoxAdapter(child: SectionHeader(title: title)),
          SliverList.separated(
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) => _NotificationTile(item: items[i]),
          ),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item});

  final AppNotification item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (icon, color) = switch (item.kind) {
      NotificationKind.welcome => (Icons.waving_hand_rounded, const Color(0xFFB45309)),
      NotificationKind.rsvp => (Icons.how_to_reg_rounded, const Color(0xFF047857)),
      NotificationKind.cancelled => (Icons.event_busy_rounded, scheme.error),
      NotificationKind.updated => (Icons.edit_calendar_rounded, const Color(0xFF7C3AED)),
      NotificationKind.info => (Icons.info_outline_rounded, scheme.primary),
    };

    return Card(
      color: item.read ? null : scheme.primary.withValues(alpha: 0.06),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: item.eventId == null ? null : () => context.push('/event/${item.eventId}'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(item.title,
                              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                        ),
                        Text(timeAgo(item.createdAt),
                            style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant)),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(item.body, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                  ],
                ),
              ),
              if (!item.read) ...[
                const SizedBox(width: 8),
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: scheme.primary, shape: BoxShape.circle),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
