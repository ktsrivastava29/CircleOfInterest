import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/responsive/breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../logic/events/events_bloc.dart';

/// Adaptive shell: bottom bar on phones, side rail on desktop/web.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  static const _paths = ['/home', '/notifications', '/profile'];

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  @override
  void initState() {
    super.initState();
    // Load events once the shell (i.e. the signed-in area) mounts.
    final userId = context.read<AuthBloc>().state.user?.id ?? '';
    context.read<EventsBloc>().add(EventsStarted(userId));
  }

  int get _index {
    final i = AppShell._paths.indexWhere((p) => widget.location.startsWith(p));
    return i < 0 ? 0 : i;
  }

  void _go(int i) => context.go(AppShell._paths[i]);

  @override
  Widget build(BuildContext context) {
    final index = _index;
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.rail;

    if (wide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: index,
              onDestinationSelected: _go,
              labelType: NavigationRailLabelType.all,
              leading: const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: _BrandMark(),
              ),
              destinations: _railDestinations,
            ),
            const VerticalDivider(width: 1),
            Expanded(child: widget.child),
          ],
        ),
      );
    }

    return Scaffold(
      body: widget.child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: _go,
        destinations: _barDestinations,
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        gradient: AppGradients.hero,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Icon(Icons.hub_rounded, color: Colors.white),
    );
  }
}

const _barDestinations = [
  NavigationDestination(
    icon: Icon(Icons.explore_outlined),
    selectedIcon: Icon(Icons.explore),
    label: 'Discover',
  ),
  NavigationDestination(
    icon: Icon(Icons.notifications_outlined),
    selectedIcon: Icon(Icons.notifications),
    label: 'Alerts',
  ),
  NavigationDestination(
    icon: Icon(Icons.person_outline),
    selectedIcon: Icon(Icons.person),
    label: 'Profile',
  ),
];

final _railDestinations = [
  for (final d in _barDestinations)
    NavigationRailDestination(
      icon: d.icon,
      selectedIcon: d.selectedIcon ?? d.icon,
      label: Text(d.label),
    ),
];
