import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/responsive/breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/initials_avatar.dart';
import '../../data/models/app_user.dart';
import '../../data/models/circle_event.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../logic/events/events_bloc.dart';

class EventDetailScreen extends StatelessWidget {
  const EventDetailScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthBloc b) => b.state.user);

    return BlocConsumer<EventsBloc, EventsState>(
      listenWhen: (prev, curr) => curr.error != null && curr.error != prev.error,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(state.error!)));
      },
      builder: (context, state) {
        final event = state.eventById(eventId);
        if (event == null || user == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyState(
              icon: Icons.event_busy_rounded,
              title: 'Event not found',
              message: 'It may have been removed or is private.',
            ),
          );
        }
        return _EventView(event: event, user: user);
      },
    );
  }
}

class _EventView extends StatelessWidget {
  const _EventView({required this.event, required this.user});

  final CircleEvent event;
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final cat = event.category;
    final hosted = event.isHosted(user.id);
    final joined = event.isJoined(user.id);

    final about = _About(event: event);
    final side = _SideCard(event: event, user: user, hosted: hosted, joined: joined);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 180,
            backgroundColor: cat.color,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              background: DecoratedBox(
                decoration: BoxDecoration(gradient: AppGradients.forColor(cat.color)),
                child: Align(
                  alignment: const Alignment(0.8, 0.6),
                  child: Icon(cat.icon, size: 110, color: Colors.white.withValues(alpha: 0.18)),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: Breakpoints.maxContent),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final wide = c.maxWidth >= Breakpoints.wide;
                      if (wide) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 3, child: about),
                            const SizedBox(width: 24),
                            SizedBox(width: 360, child: side),
                          ],
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [about, const SizedBox(height: 20), side],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }
}

class _About extends StatelessWidget {
  const _About({required this.event});

  final CircleEvent event;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final attendees = event.attendees.entries.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          event.title,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Chip(
              avatar: Icon(event.category.icon, size: 18, color: event.category.color),
              label: Text(event.category.label),
            ),
            Chip(
              avatar: Icon(
                event.privacy == EventPrivacy.public
                    ? Icons.public_rounded
                    : Icons.lock_rounded,
                size: 18,
              ),
              label: Text(event.privacy == EventPrivacy.public ? 'Public' : 'Private'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            InitialsAvatar(name: event.organizerName, radius: 16),
            const SizedBox(width: 10),
            Text(
              'Hosted by ${event.organizerName}',
              style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text('About', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(
          event.description,
          style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
        ),
        const SizedBox(height: 28),
        Text(
          'Who is going (${attendees.length})',
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        if (attendees.isEmpty)
          Text('No one yet. Be the first!',
              style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant))
        else
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final a in attendees)
                Chip(
                  avatar: InitialsAvatar(name: a.value, radius: 12),
                  label: Text(a.value),
                ),
            ],
          ),
      ],
    );
  }
}

class _SideCard extends StatelessWidget {
  const _SideCard({
    required this.event,
    required this.user,
    required this.hosted,
    required this.joined,
  });

  final CircleEvent event;
  final AppUser user;
  final bool hosted;
  final bool joined;

  void _toggle(BuildContext context) {
    context.read<EventsBloc>().add(EventRsvpToggled(
          eventId: event.id,
          userId: user.id,
          userName: user.name,
        ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final progress = event.capacity == 0
        ? 0.0
        : (event.attendees.length / event.capacity).clamp(0.0, 1.0);

    final Widget rsvp;
    if (hosted) {
      rsvp = FilledButton.tonalIcon(
        onPressed: null,
        icon: const Icon(Icons.star_rounded),
        label: const Text("You're hosting"),
      );
    } else if (joined) {
      rsvp = OutlinedButton.icon(
        onPressed: () => _toggle(context),
        icon: const Icon(Icons.check_circle_rounded),
        label: const Text("You're going · Leave"),
      );
    } else if (event.isFull) {
      rsvp = const FilledButton(onPressed: null, child: Text('Event is full'));
    } else {
      rsvp = FilledButton.icon(
        onPressed: () => _toggle(context),
        icon: const Icon(Icons.celebration_rounded),
        label: const Text("I'm in"),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _DetailRow(icon: Icons.schedule_rounded, title: formatDay(event.startsAt), subtitle: formatTime(event.startsAt)),
            const SizedBox(height: 14),
            _DetailRow(icon: Icons.place_rounded, title: event.location, subtitle: 'Venue'),
            const SizedBox(height: 16),
            // Map placeholder: swap for a real map widget once a maps key is configured.
            Container(
              height: 120,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  colors: [
                    scheme.primaryContainer,
                    scheme.tertiaryContainer,
                  ],
                ),
              ),
              child: Center(
                child: Icon(Icons.map_rounded, size: 40, color: scheme.onPrimaryContainer),
              ),
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Spots', style: theme.textTheme.labelLarge),
                Text(
                  event.spotsLeft == 0 ? 'Full' : '${event.spotsLeft} left',
                  style: theme.textTheme.labelLarge?.copyWith(color: scheme.primary),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: progress.toDouble(),
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 22),
            rsvp,
            if (hosted || joined) ...[
              const SizedBox(height: 10),
              FilledButton.tonalIcon(
                onPressed: () => context.push('/event/${event.id}/chat'),
                icon: const Icon(Icons.forum_rounded),
                label: const Text('Open group chat'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.title, required this.subtitle});

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: theme.colorScheme.onPrimaryContainer, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
