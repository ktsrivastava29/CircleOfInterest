import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/responsive/breakpoints.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/initials_avatar.dart';
import '../../data/models/app_user.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../logic/events/events_bloc.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthBloc>().state.user;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (user == null) return const SizedBox.shrink();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => context.read<AuthBloc>().add(const AuthSignedOut()),
          ),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: Breakpoints.maxForm + 120),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      InitialsAvatar(name: user.name, radius: 42),
                      const SizedBox(height: 14),
                      Text(user.name,
                          style: theme.textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(user.email,
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: scheme.onSurfaceVariant)),
                      if (user.bio.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(user.bio,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyLarge?.copyWith(height: 1.4)),
                      ],
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: () => _editProfile(context, user),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Edit profile'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              BlocBuilder<EventsBloc, EventsState>(
                builder: (context, state) {
                  final hosting =
                      state.events.where((e) => e.isHosted(user.id)).length;
                  final joined = state.events
                      .where((e) => e.isJoined(user.id) && !e.isHosted(user.id))
                      .length;
                  return Row(
                    children: [
                      Expanded(child: _Stat(label: 'Hosting', value: hosting)),
                      const SizedBox(width: 12),
                      Expanded(child: _Stat(label: 'Joined', value: joined)),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              Text('My events',
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              BlocBuilder<EventsBloc, EventsState>(
                builder: (context, state) {
                  final mine = state.mine;
                  if (mine.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        'You have not joined or hosted anything yet.',
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    );
                  }
                  return Column(
                    children: [
                      for (final e in mine)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Card(
                            child: ListTile(
                              contentPadding:
                                  const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                              leading: CircleAvatar(
                                backgroundColor: e.category.color.withValues(alpha: 0.15),
                                child: Icon(e.category.icon, color: e.category.color),
                              ),
                              title: Text(e.title,
                                  style: const TextStyle(fontWeight: FontWeight.w700)),
                              subtitle: Text(formatWhen(e.startsAt)),
                              trailing: Icon(
                                e.isHosted(user.id) ? Icons.star_rounded : Icons.check_circle_rounded,
                                color: scheme.primary,
                              ),
                              onTap: () => context.push('/event/${e.id}'),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editProfile(BuildContext context, AppUser user) async {
    final result = await showDialog<({String name, String bio})>(
      context: context,
      builder: (_) => _EditProfileDialog(user: user),
    );
    if (result != null && context.mounted) {
      context.read<AuthBloc>().add(AuthProfileUpdated(name: result.name, bio: result.bio));
    }
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Column(
          children: [
            Text('$value',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.primary,
                )),
            Text(label, style: theme.textTheme.labelLarge),
          ],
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
  final _formKey = GlobalKey<FormState>();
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
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: (v) => (v == null || v.trim().length < 2) ? 'Enter your name' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _bio,
                maxLines: 3,
                maxLength: 140,
                decoration: const InputDecoration(labelText: 'Bio'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            Navigator.pop(context, (name: _name.text.trim(), bio: _bio.text.trim()));
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
