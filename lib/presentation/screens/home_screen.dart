import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/responsive/breakpoints.dart';
import '../../data/models/event_category.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../logic/events/events_bloc.dart';
import '../../core/widgets/empty_state.dart';
import '../widgets/event_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthBloc>().state.user;
    final firstName = (user?.name ?? 'there').split(' ').first;
    final theme = Theme.of(context);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/create'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Host event'),
      ),
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Breakpoints.maxContent),
            child: RefreshIndicator(
              onRefresh: () async {
                final id = context.read<AuthBloc>().state.user?.id ?? '';
                context.read<EventsBloc>().add(EventsStarted(id));
              },
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hi, $firstName 👋',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Find your circle this week.',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const _SearchField(),
                          const SizedBox(height: 14),
                        ],
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: _CategoryBar()),
                  const SliverToBoxAdapter(child: SizedBox(height: 16)),
                  const _EventGrid(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField();

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: (v) => context.read<EventsBloc>().add(EventsSearchChanged(v)),
      decoration: const InputDecoration(
        hintText: 'Search events, places, topics…',
        prefixIcon: Icon(Icons.search_rounded),
      ),
    );
  }
}

class _CategoryBar extends StatelessWidget {
  const _CategoryBar();

  @override
  Widget build(BuildContext context) {
    final selected = context.select((EventsBloc b) => b.state.category);
    void select(EventCategory? c) =>
        context.read<EventsBloc>().add(EventsCategorySelected(c));

    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: const Text('All'),
              selected: selected == null,
              onSelected: (_) => select(null),
            ),
          ),
          for (final c in EventCategory.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                avatar: Icon(c.icon, size: 18, color: c.color),
                label: Text(c.label),
                selected: selected == c,
                onSelected: (_) => select(c),
              ),
            ),
        ],
      ),
    );
  }
}

class _EventGrid extends StatelessWidget {
  const _EventGrid();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<EventsBloc, EventsState>(
      builder: (context, state) {
        if (state.status == EventsStatus.initial ||
            state.status == EventsStatus.loading) {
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
          return const SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: Icons.search_off_rounded,
              title: 'No events match',
              message: 'Try another search, pick a different topic, or host your own.',
            ),
          );
        }

        return SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 380,
              mainAxisExtent: 250,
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
                onTap: () => context.push('/event/${e.id}'),
              );
            },
          ),
        );
      },
    );
  }
}
