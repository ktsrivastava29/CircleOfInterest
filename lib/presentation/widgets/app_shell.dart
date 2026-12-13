import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/responsive/breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../logic/events/events_bloc.dart';
import '../../logic/notifications/notifications_cubit.dart';

/// Adaptive shell: bottom bar on phones, side rail on desktop/tablet.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  static const paths = ['/home', '/notifications', '/profile'];

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  @override
  void initState() {
    super.initState();
    final userId = context.read<AuthBloc>().state.user?.id ?? '';
    context.read<EventsBloc>().add(EventsStarted(userId));
    context.read<NotificationsCubit>().load(userId);
  }

  int get _index {
    final i = AppShell.paths.indexWhere((p) => widget.location.startsWith(p));
    return i < 0 ? 0 : i;
  }

  void _go(int i) {
    if (i == 1) context.read<NotificationsCubit>().refresh();
    context.go(AppShell.paths[i]);
  }

  @override
  Widget build(BuildContext context) {
    final index = _index;
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.rail;
    final unread = context.watch<NotificationsCubit>().state.unread;

    final destinations = [
      const _Dest(Icons.explore_outlined, Icons.explore_rounded, 'Discover'),
      _Dest(Icons.notifications_outlined, Icons.notifications_rounded, 'Alerts', badge: unread),
      const _Dest(Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
    ];

    if (wide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: index,
              onDestinationSelected: _go,
              labelType: NavigationRailLabelType.all,
              leading: const Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: _BrandMark(),
              ),
              destinations: [
                for (final d in destinations)
                  NavigationRailDestination(
                    icon: _iconWithBadge(d.icon, d.badge),
                    selectedIcon: _iconWithBadge(d.selectedIcon, d.badge),
                    label: Text(d.label),
                  ),
              ],
            ),
            VerticalDivider(width: 1, color: Theme.of(context).dividerColor),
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
        destinations: [
          for (final d in destinations)
            NavigationDestination(
              icon: _iconWithBadge(d.icon, d.badge),
              selectedIcon: _iconWithBadge(d.selectedIcon, d.badge),
              label: d.label,
            ),
        ],
      ),
    );
  }

  Widget _iconWithBadge(IconData icon, int? badge) {
    final iconWidget = Icon(icon);
    if (badge == null || badge == 0) return iconWidget;
    return Badge(label: Text('$badge'), child: iconWidget);
  }
}

class _Dest {
  const _Dest(this.icon, this.selectedIcon, this.label, {this.badge});

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final int? badge;
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        gradient: AppGradients.hero,
        borderRadius: BorderRadius.circular(13),
      ),
      child: const Icon(Icons.hub_rounded, color: Colors.white, size: 22),
    );
  }
}
