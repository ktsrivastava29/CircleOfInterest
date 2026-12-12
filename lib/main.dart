import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'config/routes/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/app_repository.dart';
import 'data/repositories/in_memory_app_repository.dart';
import 'logic/auth/auth_bloc.dart';
import 'logic/events/events_bloc.dart';

void main() {
  runApp(CircleOfInterestApp(repository: InMemoryAppRepository()));
}

class CircleOfInterestApp extends StatefulWidget {
  const CircleOfInterestApp({super.key, required this.repository});

  final AppRepository repository;

  @override
  State<CircleOfInterestApp> createState() => _CircleOfInterestAppState();
}

class _CircleOfInterestAppState extends State<CircleOfInterestApp> {
  late final AuthBloc _auth = AuthBloc(widget.repository)
    ..add(const AuthStarted());
  late final EventsBloc _events = EventsBloc(widget.repository);
  late final GoRouter _router = AppRouter.create(_auth);

  @override
  void dispose() {
    _router.dispose();
    _events.close();
    _auth.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<AppRepository>.value(
      value: widget.repository,
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: _auth),
          BlocProvider.value(value: _events),
        ],
        child: MaterialApp.router(
          title: 'CircleOfInterest',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: ThemeMode.system,
          routerConfig: _router,
        ),
      ),
    );
  }
}
