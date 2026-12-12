import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/app_user.dart';
import '../../data/repositories/app_repository.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

final class AuthSignInRequested extends AuthEvent {
  const AuthSignInRequested({required this.email, required this.password});

  final String email;
  final String password;

  @override
  List<Object?> get props => [email, password];
}

final class AuthSignUpRequested extends AuthEvent {
  const AuthSignUpRequested({
    required this.name,
    required this.email,
    required this.password,
  });

  final String name;
  final String email;
  final String password;

  @override
  List<Object?> get props => [name, email, password];
}

final class AuthProfileUpdated extends AuthEvent {
  const AuthProfileUpdated({required this.name, required this.bio});

  final String name;
  final String bio;

  @override
  List<Object?> get props => [name, bio];
}

final class AuthSignedOut extends AuthEvent {
  const AuthSignedOut();
}

enum AuthStatus { unknown, unauthenticated, authenticated }

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.user,
    this.busy = false,
    this.error,
  });

  final AuthStatus status;
  final AppUser? user;
  final bool busy;
  final String? error;

  @override
  List<Object?> get props => [status, user, busy, error];
}

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._repo) : super(const AuthState()) {
    on<AuthStarted>(_onStarted);
    on<AuthSignInRequested>(
      (e, emit) => _run(emit, () => _repo.signIn(email: e.email, password: e.password)),
    );
    on<AuthSignUpRequested>(
      (e, emit) => _run(
        emit,
        () => _repo.signUp(name: e.name, email: e.email, password: e.password),
      ),
    );
    on<AuthProfileUpdated>(_onProfileUpdated);
    on<AuthSignedOut>(_onSignedOut);
  }

  final AppRepository _repo;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    final user = await _repo.currentUser();
    emit(user == null
        ? const AuthState(status: AuthStatus.unauthenticated)
        : AuthState(status: AuthStatus.authenticated, user: user));
  }

  Future<void> _run(
    Emitter<AuthState> emit,
    Future<AppUser> Function() action,
  ) async {
    emit(AuthState(status: state.status, user: state.user, busy: true));
    try {
      final user = await action();
      emit(AuthState(status: AuthStatus.authenticated, user: user));
    } on AppException catch (err) {
      emit(AuthState(status: AuthStatus.unauthenticated, error: err.message));
    }
  }

  Future<void> _onProfileUpdated(
    AuthProfileUpdated event,
    Emitter<AuthState> emit,
  ) async {
    final current = state.user;
    if (current == null) return;
    try {
      final updated = await _repo.updateProfile(
        userId: current.id,
        name: event.name,
        bio: event.bio,
      );
      emit(AuthState(status: AuthStatus.authenticated, user: updated));
    } on AppException catch (err) {
      emit(AuthState(status: AuthStatus.authenticated, user: current, error: err.message));
    }
  }

  Future<void> _onSignedOut(AuthSignedOut event, Emitter<AuthState> emit) async {
    await _repo.signOut();
    emit(const AuthState(status: AuthStatus.unauthenticated));
  }
}
