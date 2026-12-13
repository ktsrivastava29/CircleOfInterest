import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/responsive/breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/date_badge.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/initials_avatar.dart';
import '../../core/widgets/page_container.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/status_pill.dart';
import '../../data/models/app_user.dart';
import '../../data/models/circle_event.dart';
import '../../data/repositories/app_repository.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../logic/events/events_bloc.dart';

class EventDetailScreen extends StatelessWidget {
  const EventDetailScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthBloc b) => b.state.user);

    return BlocConsumer<EventsBloc, EventsState>(
      listenWhen: (p, c) => c.error != null || (c.message != null && c.message != p.message),
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(state.error ?? state.message!)));
      },
      builder: (context, state) {
        final event = state.eventById(eventId);
        if (event == null || user == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyState(
              icon: Icons.event_busy_rounded,
              title: 'Event not found',
              message: 'It may have been cancelled or is private.',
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

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 260,
            backgroundColor: cat.color,
            foregroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            title: Text(event.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.pin,
              background: _Hero(event: event),
            ),
          ),
          SliverToBoxAdapter(
            child: PageContainer(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
                child: LayoutBuilder(
                  builder: (context, c) {
                    final about = _About(event: event);
                    final side = _SidePanel(event: event, user: user, hosted: hosted, joined: joined);
                    if (c.maxWidth >= Breakpoints.wide) {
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
                      children: [side, const SizedBox(height: 24), about],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.event});

  final CircleEvent event;

  @override
  Widget build(BuildContext context) {
    final cat = event.category;
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(decoration: BoxDecoration(gradient: AppGradients.forColor(cat.color))),
        Positioned(
          right: -20,
          top: 20,
          child: Icon(cat.icon, size: 200, color: Colors.white.withValues(alpha: 0.12)),
        ),
        Positioned(
          left: 20,
          right: 20,
          bottom: 24,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(cat.icon, size: 14, color: Colors.white),
                    const SizedBox(width: 6),
                    Text(cat.label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                event.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 10),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => _showHost(context, event),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    'Hosted by ${event.organizerName} · View profile',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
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
        const SectionHeader(title: 'About'),
        Text(event.description, style: theme.textTheme.bodyLarge?.copyWith(height: 1.6)),
        const SizedBox(height: 28),
        SectionHeader(title: 'Who is going (${attendees.length})'),
        if (attendees.isEmpty)
          Text('No one has RSVP’d yet. Be the first!',
              style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant))
        else
          Card(
            child: Column(
              children: [
                for (var i = 0; i < attendees.length; i++) ...[
                  if (i > 0) const Divider(height: 1, indent: 64),
                  ListTile(
                    leading: InitialsAvatar(name: attendees[i].value, radius: 18),
                    title: Text(attendees[i].value, style: const TextStyle(fontWeight: FontWeight.w600)),
                    trailing: attendees[i].key == event.organizerId
                        ? const StatusPill(label: 'Host', color: AppColors.brand)
                        : null,
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _SidePanel extends StatelessWidget {
  const _SidePanel({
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
    context.read<EventsBloc>().add(EventRsvpToggled(eventId: event.id, userId: user.id));
  }

  Future<void> _cancel(BuildContext context) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Cancel this event?',
      message: 'Attendees will be notified and the event will be removed for everyone.',
      confirmLabel: 'Cancel event',
      destructive: true,
    );
    if (ok && context.mounted) {
      context.read<EventsBloc>().add(EventCancelled(eventId: event.id, userId: user.id));
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final progress = event.capacity == 0
        ? 0.0
        : (event.attendees.length / event.capacity).clamp(0.0, 1.0).toDouble();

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
        icon: const Icon(Icons.check_circle_rounded, color: AppColors.success),
        label: const Text("You're going · Leave"),
      );
    } else if (event.isFull) {
      rsvp = const FilledButton(onPressed: null, child: Text('Event is full'));
    } else {
      rsvp = FilledButton.icon(
        onPressed: () => _toggle(context),
        icon: const Icon(Icons.how_to_reg_rounded),
        label: const Text("Count me in"),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                DateBadge(date: event.startsAt, width: 60),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(formatDay(event.startsAt), style: theme.textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(formatTime(event.startsAt),
                          style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _InfoLine(icon: Icons.place_outlined, text: event.location),
            const SizedBox(height: 12),
            _InfoLine(
              icon: event.privacy == EventPrivacy.public ? Icons.public_rounded : Icons.lock_outline_rounded,
              text: event.privacy == EventPrivacy.public ? 'Public event' : 'Invite only',
            ),
            const SizedBox(height: 18),
            Container(
              height: 110,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: LinearGradient(
                  colors: [scheme.primary.withValues(alpha: 0.18), scheme.primary.withValues(alpha: 0.06)],
                ),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.map_outlined, size: 32, color: scheme.primary),
                    const SizedBox(height: 4),
                    Text(event.location,
                        style: theme.textTheme.labelMedium?.copyWith(color: scheme.primary),
                        textAlign: TextAlign.center),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Capacity', style: theme.textTheme.titleSmall),
                Flexible(
                  child: Text(
                    event.isFull ? 'Full' : '${event.spotsLeft} of ${event.capacity} spots left',
                    textAlign: TextAlign.end,
                    style: theme.textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(value: progress, minHeight: 8),
            ),
            const SizedBox(height: 22),
            rsvp,
            if (hosted || joined) ...[
              const SizedBox(height: 10),
              FilledButton.tonalIcon(
                onPressed: () => context.push('/event/${event.id}/chat'),
                icon: const Icon(Icons.forum_outlined),
                label: const Text('Open group chat'),
              ),
            ],
            if (hosted) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => context.push('/event/${event.id}/edit'),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit event'),
              ),
              if (event.privacy == EventPrivacy.private) ...[
                const SizedBox(height: 14),
                _InviteCode(eventId: event.id),
              ],
              const SizedBox(height: 8),
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: scheme.error),
                onPressed: () => _cancel(context),
                icon: const Icon(Icons.event_busy_outlined),
                label: const Text('Cancel event'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 20, color: scheme.onSurfaceVariant),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
      ],
    );
  }
}

/// Host-only: shows the invite code for a private event with a copy button.
class _InviteCode extends StatefulWidget {
  const _InviteCode({required this.eventId});

  final String eventId;

  @override
  State<_InviteCode> createState() => _InviteCodeState();
}

class _InviteCodeState extends State<_InviteCode> {
  String? _code;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final code = await context.read<AppRepository>().inviteCode(widget.eventId);
      if (mounted) setState(() => _code = code);
    } on AppException {
      // Shown as "unavailable" below.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (_loading) return const LinearProgressIndicator();
    final code = _code;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.lock_outline_rounded, color: scheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              code == null ? 'Invite code unavailable' : 'Invite code: $code',
              style: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1),
            ),
          ),
          if (code != null)
            IconButton(
              tooltip: 'Copy code',
              icon: const Icon(Icons.copy_rounded),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: code));
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(const SnackBar(content: Text('Invite code copied')));
              },
            ),
        ],
      ),
    );
  }
}

/// Opens the organizer's profile with a button to message them in the event chat.
void _showHost(BuildContext context, CircleEvent event) {
  final repo = context.read<AppRepository>();
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => FutureBuilder<AppUser?>(
      future: repo.profile(event.organizerId),
      builder: (_, snap) {
        final host = snap.data;
        final theme = Theme.of(sheetContext);
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                InitialsAvatar(name: event.organizerName, radius: 26),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(event.organizerName, style: theme.textTheme.titleLarge),
                ),
              ]),
              const SizedBox(height: 14),
              if (snap.connectionState == ConnectionState.waiting)
                const LinearProgressIndicator()
              else
                Text(
                  (host?.bio.isNotEmpty ?? false) ? host!.bio : 'No bio yet.',
                  style: theme.textTheme.bodyMedium,
                ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  context.push('/event/${event.id}/chat');
                },
                icon: const Icon(Icons.forum_outlined),
                label: Text('Message ${event.organizerName}'),
              ),
            ],
          ),
        );
      },
    ),
  );
}
