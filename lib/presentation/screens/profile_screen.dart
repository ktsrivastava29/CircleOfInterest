import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/responsive/breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/initials_avatar.dart';
import '../../core/widgets/page_container.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/status_pill.dart';
import '../../data/models/app_user.dart';
import '../../data/models/circle_event.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../logic/events/events_bloc.dart';
import '../../logic/notifications/notifications_cubit.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthBloc b) => b.state.user);
    if (user == null) return const SizedBox.shrink();
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.wide;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: PageContainer(
          maxWidth: 900,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _Header(user: user)),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: BlocBuilder<EventsBloc, EventsState>(
                    builder: (context, s) {
                      final hosted = s.events.where((e) => e.isHosted(user.id)).length;
                      final going = s.events.where((e) => e.isJoined(user.id)).length;
                      return _Stats(hosted: hosted, going: going, total: s.events.length);
                    },
                  ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(wide ? 28 : 20, 16, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: SectionHeader(title: 'Your events'),
                ),
              ),
              BlocBuilder<EventsBloc, EventsState>(
                builder: (context, s) {
                  final items = s.history;
                  if (items.isEmpty) {
                    return const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: EmptyState(
                          icon: Icons.event_available_rounded,
                          title: 'No events yet',
                          message: 'Events you host or join will appear here.',
                        ),
                      ),
                    );
                  }
                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                    sliver: SliverList.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) => _HistoryTile(event: items[i], userId: user.id),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.user});

  final AppUser user;

  Future<void> _edit(BuildContext context, AppUser user) async {
    final result = await showDialog<({String name, String bio})>(
      context: context,
      builder: (_) => _EditProfileDialog(user: user),
    );
    if (result != null && context.mounted) {
      context.read<AuthBloc>().add(AuthProfileUpdated(name: result.name, bio: result.bio));
    }
  }

  Future<void> _signOut(BuildContext context) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Log out?',
      message: 'You can log back in any time.',
      confirmLabel: 'Log out',
    );
    if (ok && context.mounted) {
      context.read<NotificationsCubit>().clear();
      context.read<AuthBloc>().add(const AuthSignedOut());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          height: 150,
          decoration: const BoxDecoration(gradient: AppGradients.hero),
          padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
          child: Align(
            alignment: Alignment.topRight,
            child: IconButton(
              tooltip: 'Log out',
              style: IconButton.styleFrom(foregroundColor: Colors.white),
              onPressed: () => _signOut(context),
              icon: const Icon(Icons.logout_rounded),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 96, 20, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(color: scheme.surface, shape: BoxShape.circle),
                child: InitialsAvatar(name: user.name, radius: 40),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.name, style: theme.textTheme.headlineSmall),
                      Text(user.email,
                          style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                    ],
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _edit(context, user),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.hosted, required this.going, required this.total});

  final int hosted;
  final int going;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _Stat(label: 'Hosting', value: hosted, color: AppColors.brand),
        const SizedBox(width: 10),
        _Stat(label: 'Going', value: going, color: AppColors.success),
        const SizedBox(width: 10),
        _Stat(label: 'Events', value: total, color: AppColors.accent),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.color});

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              Text('$value', style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(label, style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.event, required this.userId});

  final CircleEvent event;
  final String userId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hosted = event.isHosted(userId);
    final past = event.startsAt.isBefore(DateTime.now());
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        onTap: () => context.push('/event/${event.id}'),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            gradient: AppGradients.forColor(event.category.color),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(event.category.icon, color: Colors.white),
        ),
        title: Text(event.title, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(formatWhen(event.startsAt),
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
        trailing: StatusPill(
          label: past ? 'Past' : (hosted ? 'Hosting' : 'Going'),
          color: past ? scheme.onSurfaceVariant : (hosted ? AppColors.brand : AppColors.success),
        ),
      ),
    );
  }
}

class _EditProfileDialog extends StatefulWidget {
  const _EditProfileDialog({required this.user});

  final AppUser user;

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  late final _name = TextEditingController(text: widget.user.name);
  late final _bio = TextEditingController(text: widget.user.bio);

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit profile'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _bio,
              maxLines: 3,
              maxLength: 160,
              decoration: const InputDecoration(labelText: 'Bio', alignLabelWithHint: true),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            final name = _name.text.trim();
            if (name.length < 2) return;
            Navigator.pop(context, (name: name, bio: _bio.text.trim()));
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
