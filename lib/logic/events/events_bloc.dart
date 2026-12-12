import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/circle_event.dart';
import '../../data/models/event_category.dart';
import '../../data/repositories/app_repository.dart';

sealed class EventsEvent extends Equatable {
  const EventsEvent();

  @override
  List<Object?> get props => [];
}

final class EventsStarted extends EventsEvent {
  const EventsStarted(this.userId);

  final String userId;

  @override
  List<Object?> get props => [userId];
}

final class EventsSearchChanged extends EventsEvent {
  const EventsSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

/// `null` means "All categories".
final class EventsCategorySelected extends EventsEvent {
  const EventsCategorySelected(this.category);

  final EventCategory? category;

  @override
  List<Object?> get props => [category];
}

final class EventCreated extends EventsEvent {
  const EventCreated(this.event);

  final CircleEvent event;

  @override
  List<Object?> get props => [event];
}

final class EventRsvpToggled extends EventsEvent {
  const EventRsvpToggled({
    required this.eventId,
    required this.userId,
    required this.userName,
  });

  final String eventId;
  final String userId;
  final String userName;

  @override
  List<Object?> get props => [eventId, userId, userName];
}

enum EventsStatus { initial, loading, ready, failure }

class EventsState extends Equatable {
  const EventsState({
    this.status = EventsStatus.initial,
    this.events = const [],
    this.userId = '',
    this.query = '',
    this.category,
    this.error,
  });

  final EventsStatus status;
  final List<CircleEvent> events;
  final String userId;
  final String query;
  final EventCategory? category;

  /// Set for one emitted state after a failed action, so listeners can show it.
  final String? error;

  EventsState copyWith({
    EventsStatus? status,
    List<CircleEvent>? events,
    String? userId,
    String? query,
    EventCategory? category,
    bool clearCategory = false,
    String? error,
  }) =>
      EventsState(
        status: status ?? this.status,
        events: events ?? this.events,
        userId: userId ?? this.userId,
        query: query ?? this.query,
        category: clearCategory ? null : (category ?? this.category),
        error: error,
      );

  /// Upcoming events the current user may see, filtered by search and category.
  List<CircleEvent> get visible {
    final cutoff = DateTime.now().subtract(const Duration(hours: 3));
    final q = query.trim().toLowerCase();
    final result = events.where((e) {
      if (!e.canSee(userId)) return false;
      if (e.startsAt.isBefore(cutoff)) return false;
      if (category != null && e.category != category) return false;
      if (q.isEmpty) return true;
      return e.title.toLowerCase().contains(q) ||
          e.description.toLowerCase().contains(q) ||
          e.location.toLowerCase().contains(q) ||
          e.category.label.toLowerCase().contains(q);
    }).toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    return result;
  }

  /// Events the user hosts or has joined, soonest first.
  List<CircleEvent> get mine {
    final result = events
        .where((e) => e.isHosted(userId) || e.isJoined(userId))
        .toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    return result;
  }

  CircleEvent? eventById(String id) {
    for (final e in events) {
      if (e.id == id) return e;
    }
    return null;
  }

  @override
  List<Object?> get props => [status, events, userId, query, category, error];
}

class EventsBloc extends Bloc<EventsEvent, EventsState> {
  EventsBloc(this._repo) : super(const EventsState()) {
    on<EventsStarted>(_onStarted);
    on<EventsSearchChanged>(
      (e, emit) => emit(state.copyWith(query: e.query)),
    );
    on<EventsCategorySelected>(
      (e, emit) => emit(state.copyWith(
        category: e.category,
        clearCategory: e.category == null,
      )),
    );
    on<EventCreated>(_onCreated);
    on<EventRsvpToggled>(_onRsvp);
  }

  final AppRepository _repo;

  Future<void> _onStarted(EventsStarted event, Emitter<EventsState> emit) async {
    emit(state.copyWith(status: EventsStatus.loading, userId: event.userId));
    try {
      final events = await _repo.fetchEvents();
      emit(state.copyWith(status: EventsStatus.ready, events: events));
    } on AppException catch (e) {
      emit(state.copyWith(status: EventsStatus.failure, error: e.message));
    }
  }

  Future<void> _onCreated(EventCreated event, Emitter<EventsState> emit) async {
    try {
      final created = await _repo.createEvent(event.event);
      emit(state.copyWith(events: [...state.events, created]));
    } on AppException catch (e) {
      emit(state.copyWith(error: e.message));
    }
  }

  Future<void> _onRsvp(EventRsvpToggled event, Emitter<EventsState> emit) async {
    final current = state.eventById(event.eventId);
    if (current == null) return;
    final join = !current.isJoined(event.userId);
    try {
      final updated = await _repo.setRsvp(
        eventId: event.eventId,
        userId: event.userId,
        userName: event.userName,
        join: join,
      );
      emit(state.copyWith(
        events: [
          for (final e in state.events) e.id == updated.id ? updated : e,
        ],
      ));
    } on AppException catch (e) {
      emit(state.copyWith(error: e.message));
    }
  }
}
