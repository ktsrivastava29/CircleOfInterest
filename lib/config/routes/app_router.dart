import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../logic/auth/auth_bloc.dart';
import '../../logic/events/events_bloc.dart';
import '../../presentation/screens/chat_screen.dart';
import '../../presentation/screens/create_event_screen.dart';
import '../../presentation/screens/event_detail_screen.dart';
import '../../presentation/screens/home_screen.dart';
import '../../presentation/screens/login_screen.dart';
import '../../presentation/screens/notifications_screen.dart';
import '../../presentation/screens/profile_screen.dart';
import '../../presentation/screens/splash_screen.dart';
import '../../presentation/widgets/app_shell.dart';

abstract final class AppRouter {
  static GoRouter create(AuthBloc auth) => GoRouter(
        initialLocation: '/splash',
        refreshListenable: _AuthListenable(auth.stream),
        redirect: (context, state) {
          final loc = state.matchedLocation;
          switch (auth.state.status) {
            case AuthStatus.unknown:
              return loc == '/splash' ? null : '/splash';
            case AuthStatus.unauthenticated:
              return loc == '/login' ? null : '/login';
            case AuthStatus.authenticated:
              return (loc == '/splash' || loc == '/login') ? '/home' : null;
          }
        },
        routes: [
          GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
          GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
          ShellRoute(
            builder: (context, state, child) => AppShell(
              location: state.matchedLocation,
              child: child,
            ),
            routes: [
              GoRoute(
                path: '/home',
                pageBuilder: (_, _) => const NoTransitionPage(child: HomeScreen()),
              ),
              GoRoute(
                path: '/notifications',
                pageBuilder: (_, _) => const NoTransitionPage(child: NotificationsScreen()),
              ),
              GoRoute(
                path: '/profile',
                pageBuilder: (_, _) => const NoTransitionPage(child: ProfileScreen()),
              ),
            ],
          ),
          GoRoute(path: '/create', builder: (_, _) => const CreateEventScreen()),
          GoRoute(
            path: '/event/:id/edit',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              final event = context.read<EventsBloc>().state.eventById(id);
              return CreateEventScreen(existing: event);
            },
          ),
          GoRoute(
            path: '/event/:id',
            builder: (_, state) => EventDetailScreen(eventId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: '/event/:id/chat',
            builder: (_, state) => ChatScreen(eventId: state.pathParameters['id']!),
          ),
        ],
      );
}

/// Re-runs the router redirect whenever auth state changes.
class _AuthListenable extends ChangeNotifier {
  _AuthListenable(Stream<AuthState> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<AuthState> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
