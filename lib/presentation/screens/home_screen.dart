import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/responsive/breakpoints.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/page_container.dart';
import '../../core/widgets/section_header.dart';
import '../../data/models/event_category.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../logic/events/events_bloc.dart';
import '../widgets/event_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthBloc b) => b.state.user);
    final firstName = (user?.name ?? 'there').split(' ').first;
    final theme = Theme.of(context);
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.wide;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/create'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New event'),
      ),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            final id = context.read<AuthBloc>().state.user?.id ?? '';
            context.read<EventsBloc>().add(EventsStarted(id));
          },
          child: PageContainer(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${greeting()}, $firstName',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text('Discover', style: theme.textTheme.headlineMedium),
                        const SizedBox(height: 18),
                        _Toolbar(wide: wide),
                        const SizedBox(height: 14),
                        const _CategoryBar(),
                        const SizedBox(height: 10),
                        const _DateAndPlaceFilters(),
                        const _JoinByCodeButton(),
                        const SizedBox(height: 4),
                      ],
                    ),
                  ),
                ),
                const _EventList(),
                const SliverToBoxAdapter(child: SizedBox(height: 100)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({required this.wide});

  final bool wide;

  @override
  Widget build(BuildContext context) {
    final search = TextField(
      onChanged: (v) => context.read<EventsBloc>().add(EventsSearchChanged(v)),
      decoration: const InputDecoration(
        hintText: 'Search events, places or topics',
        prefixIcon: Icon(Icons.search_rounded),
      ),
    );
    final scope = BlocBuilder<EventsBloc, EventsState>(
      buildWhen: (p, c) => p.scope != c.scope,
      builder: (context, state) => SegmentedButton<EventScope>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: EventScope.all, label: Text('All')),
          ButtonSegment(value: EventScope.joined, label: Text('Going')),
          ButtonSegment(value: EventScope.hosting, label: Text('Hosting')),
        ],
        selected: {state.scope},
        onSelectionChanged: (s) => context.read<EventsBloc>().add(EventsScopeSelected(s.first)),
      ),
    );

    if (wide) {
      return Row(
        children: [
          Expanded(child: search),
          const SizedBox(width: 12),
          scope,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [search, const SizedBox(height: 12), scope],
    );
  }
}

class _CategoryBar extends StatelessWidget {
  const _CategoryBar();

  @override
  Widget build(BuildContext context) {
    final selected = context.select((EventsBloc b) => b.state.category);
    void select(EventCategory? c) => context.read<EventsBloc>().add(EventsCategorySelected(c));

    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: const Text('All topics'),
              selected: selected == null,
              onSelected: (_) => select(null),
            ),
          ),
          for (final c in EventCategory.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                avatar: Icon(c.icon, size: 16, color: selected == c ? Colors.white : c.color),
                label: Text(c.label),
                selected: selected == c,
                selectedColor: c.color,
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: selected == c ? Colors.white : null,
                ),
                onSelected: (_) => select(c),
              ),
            ),
        ],
      ),
    );
  }
}

class _EventList extends StatelessWidget {
  const _EventList();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<EventsBloc, EventsState>(
      listenWhen: (p, c) => c.error != null || (c.message != null && c.message != p.message),
      listener: (context, state) {
        final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
        messenger.showSnackBar(SnackBar(content: Text(state.error ?? state.message!)));
      },
      builder: (context, state) {
        if (state.status == EventsStatus.initial || state.status == EventsStatus.loading) {
          return const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (state.status == EventsStatus.failure) {
          return SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: Icons.cloud_off_rounded,
              title: "Couldn't load events",
              message: state.error,
            ),
          );
        }

        final events = state.visible;
        if (events.isEmpty) {
          return SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: state.scope == EventScope.all ? Icons.search_off_rounded : Icons.event_note_rounded,
              title: switch (state.scope) {
                EventScope.all => 'No events match',
                EventScope.joined => "You haven't joined anything yet",
                EventScope.hosting => "You're not hosting anything yet",
              },
              message: state.scope == EventScope.all
                  ? 'Try another search or topic, or host your own event.'
                  : 'Upcoming events will show up here.',
              action: FilledButton.icon(
                onPressed: () => context.push('/create'),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Host an event'),
              ),
            ),
          );
        }

        final wide = MediaQuery.sizeOf(context).width >= Breakpoints.wide;
        final header = SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
          sliver: SliverToBoxAdapter(
            child: SectionHeader(
              title: '${events.length} upcoming ${events.length == 1 ? 'event' : 'events'}',
            ),
          ),
        );

        void open(String id) => context.push('/event/$id');

        if (wide) {
          return SliverMainAxisGroup(slivers: [
            header,
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 360,
                  mainAxisExtent: 300,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                ),
                itemCount: events.length,
                itemBuilder: (context, i) {
                  final e = events[i];
                  return EventCard(
                    event: e,
                    joined: e.isJoined(state.userId),
                    hosted: e.isHosted(state.userId),
                    onTap: () => open(e.id),
                  );
                },
              ),
            ),
          ]);
        }

        return SliverMainAxisGroup(slivers: [
          header,
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
            sliver: SliverList.separated(
              itemCount: events.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final e = events[i];
                return EventRow(
                  event: e,
                  joined: e.isJoined(state.userId),
                  hosted: e.isHosted(state.userId),
                  onTap: () => open(e.id),
                );
              },
            ),
          ),
        ]);
      },
    );
  }
}

class _DateAndPlaceFilters extends StatelessWidget {
  const _DateAndPlaceFilters();

  @override
  Widget build(BuildContext context) {
    final selected = context.select((EventsBloc b) => b.state.dateFilter);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final f in DateFilter.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f.label),
                    selected: selected == f,
                    onSelected: (_) => context.read<EventsBloc>().add(EventDateFilterChanged(f)),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          onChanged: (v) => context.read<EventsBloc>().add(EventLocationChanged(v)),
          decoration: const InputDecoration(
            isDense: true,
            hintText: 'Filter by place (e.g. Library)',
            prefixIcon: Icon(Icons.place_outlined, size: 20),
          ),
        ),
      ],
    );
  }
}

class _JoinByCodeButton extends StatelessWidget {
  const _JoinByCodeButton();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: () => _showJoinDialog(context),
        icon: const Icon(Icons.vpn_key_outlined),
        label: const Text('Have an invite code?'),
      ),
    );
  }
}

Future<void> _showJoinDialog(BuildContext context) async {
  final code = await showDialog<String>(
    context: context,
    builder: (_) => const _JoinCodeDialog(),
  );
  if (code != null && code.trim().isNotEmpty && context.mounted) {
    context.read<EventsBloc>().add(EventJoinedByCode(code));
  }
}

/// Owns its controller so it is disposed only after the dialog is gone.
class _JoinCodeDialog extends StatefulWidget {
  const _JoinCodeDialog();

  @override
  State<_JoinCodeDialog> createState() => _JoinCodeDialogState();
}

class _JoinCodeDialogState extends State<_JoinCodeDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Join a private event'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.characters,
        decoration: const InputDecoration(labelText: 'Invite code'),
        onSubmitted: (v) => Navigator.of(context).pop(v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Join'),
        ),
      ],
    );
  }
}
