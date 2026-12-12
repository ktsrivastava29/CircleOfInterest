import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/app_config.dart';
import 'config/routes/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/db/app_database.dart';
import 'data/repositories/app_repository.dart';
import 'data/repositories/local_app_repository.dart';
import 'data/repositories/supabase_app_repository.dart';
import 'logic/auth/auth_bloc.dart';
import 'logic/events/events_bloc.dart';
import 'logic/notifications/notifications_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final AppRepository repository;
  if (AppConfig.useSupabase) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      anonKey: AppConfig.supabaseAnonKey,
    );
    repository = SupabaseAppRepository(Supabase.instance.client);
  } else {
    repository = LocalAppRepository(await AppDatabase.open());
  }

  runApp(CircleOfInterestApp(repository: repository));
}

class CircleOfInterestApp extends StatefulWidget {
  const CircleOfInterestApp({super.key, required this.repository});

  final AppRepository repository;

  @override
  State<CircleOfInterestApp> createState() => _CircleOfInterestAppState();
}

class _CircleOfInterestAppState extends State<CircleOfInterestApp> {
  late final AuthBloc _auth = AuthBloc(widget.repository)..add(const AuthStarted());
  late final EventsBloc _events = EventsBloc(widget.repository);
  late final NotificationsCubit _notifications = NotificationsCubit(widget.repository);
  late final GoRouter _router = AppRouter.create(_auth);

  @override
  void dispose() {
    _router.dispose();
    _notifications.close();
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
          BlocProvider.value(value: _notifications),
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
