import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/circle_event.dart';
import '../../data/models/event_category.dart';
import '../../data/repositories/app_repository.dart';

/// Which slice of events the Discover tab shows.
enum EventScope { all, joined, hosting }

/// When an event starts, relative to now.
enum DateFilter {
  any('Any time'),
  today('Today'),
  week('This week'),
  month('This month');

  const DateFilter(this.label);

  final String label;
}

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

final class EventsScopeSelected extends EventsEvent {
  const EventsScopeSelected(this.scope);

  final EventScope scope;

  @override
  List<Object?> get props => [scope];
}

final class EventCreated extends EventsEvent {
  const EventCreated(this.event);

  final CircleEvent event;

  @override
  List<Object?> get props => [event];
}

final class EventDateFilterChanged extends EventsEvent {
  const EventDateFilterChanged(this.filter);

  final DateFilter filter;

  @override
  List<Object?> get props => [filter];
}

final class EventLocationChanged extends EventsEvent {
  const EventLocationChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

final class EventUpdated extends EventsEvent {
  const EventUpdated(this.event);

  final CircleEvent event;

  @override
  List<Object?> get props => [event];
}

final class EventJoinedByCode extends EventsEvent {
  const EventJoinedByCode(this.code);

  final String code;

  @override
  List<Object?> get props => [code];
}

final class EventRsvpToggled extends EventsEvent {
  const EventRsvpToggled({required this.eventId, required this.userId});

  final String eventId;
  final String userId;

  @override
  List<Object?> get props => [eventId, userId];
}

final class EventCancelled extends EventsEvent {
  const EventCancelled({required this.eventId, required this.userId});

  final String eventId;
  final String userId;

  @override
  List<Object?> get props => [eventId, userId];
}

enum EventsStatus { initial, loading, ready, failure }

class EventsState extends Equatable {
  const EventsState({
    this.status = EventsStatus.initial,
    this.events = const [],
    this.userId = '',
    this.query = '',
    this.category,
    this.scope = EventScope.all,
    this.dateFilter = DateFilter.any,
    this.locationQuery = '',
    this.error,
    this.message,
  });

  final EventsStatus status;
  final List<CircleEvent> events;
  final String userId;
  final String query;
  final EventCategory? category;
  final EventScope scope;
  final DateFilter dateFilter;
  final String locationQuery;

  /// Set for one emitted state after a failed action, so the UI can show it.
  final String? error;

  /// Set for one emitted state after a successful action (e.g. "You're in").
  final String? message;

  EventsState copyWith({
    EventsStatus? status,
    List<CircleEvent>? events,
    String? userId,
    String? query,
    EventCategory? category,
    bool clearCategory = false,
    EventScope? scope,
    DateFilter? dateFilter,
    String? locationQuery,
    String? error,
    String? message,
  }) =>
      EventsState(
        status: status ?? this.status,
        events: events ?? this.events,
        userId: userId ?? this.userId,
        query: query ?? this.query,
        category: clearCategory ? null : (category ?? this.category),
        scope: scope ?? this.scope,
        dateFilter: dateFilter ?? this.dateFilter,
        locationQuery: locationQuery ?? this.locationQuery,
        error: error,
        message: message,
      );

  bool _inDateRange(DateTime start) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    return switch (dateFilter) {
      DateFilter.any => true,
      DateFilter.today => start.isBefore(tomorrow),
      DateFilter.week => start.isBefore(today.add(const Duration(days: 7))),
      DateFilter.month => start.isBefore(DateTime(now.year, now.month + 1, now.day)),
    };
  }

  bool _relevant(CircleEvent e) {
    if (!e.canSee(userId)) return false;
    return switch (scope) {
      EventScope.all => true,
      EventScope.joined => e.isJoined(userId),
      EventScope.hosting => e.isHosted(userId),
    };
  }

  /// Upcoming events the current user may see, filtered by scope, search and category.
  List<CircleEvent> get visible {
    final cutoff = DateTime.now().subtract(const Duration(hours: 3));
    final q = query.trim().toLowerCase();
    final result = events.where((e) {
      if (!_relevant(e)) return false;
      if (e.startsAt.isBefore(cutoff)) return false;
      if (category != null && e.category != category) return false;
      if (!_inDateRange(e.startsAt)) return false;
      final place = locationQuery.trim().toLowerCase();
      if (place.isNotEmpty && !e.location.toLowerCase().contains(place)) return false;
      if (q.isEmpty) return true;
      return e.title.toLowerCase().contains(q) ||
          e.description.toLowerCase().contains(q) ||
          e.location.toLowerCase().contains(q) ||
          e.category.label.toLowerCase().contains(q);
    }).toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    return result;
  }

  /// Upcoming events the user hosts or has joined, soonest first.
  List<CircleEvent> get mine {
    final cutoff = DateTime.now().subtract(const Duration(hours: 3));
    return events
        .where((e) => (e.isHosted(userId) || e.isJoined(userId)) && e.startsAt.isAfter(cutoff))
        .toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
  }

  /// Past and upcoming events the user hosts or joined.
  List<CircleEvent> get history {
    return events.where((e) => e.isHosted(userId) || e.isJoined(userId)).toList()
      ..sort((a, b) => b.startsAt.compareTo(a.startsAt));
  }

  CircleEvent? eventById(String id) {
    for (final e in events) {
      if (e.id == id) return e;
    }
    return null;
  }

  @override
  List<Object?> get props => [
        status,
        events,
        userId,
        query,
        category,
        scope,
        dateFilter,
        locationQuery,
        error,
        message,
      ];
}

class EventsBloc extends Bloc<EventsEvent, EventsState> {
  EventsBloc(this._repo) : super(const EventsState()) {
    on<EventsStarted>(_onStarted);
    on<EventsSearchChanged>((e, emit) => emit(state.copyWith(query: e.query)));
    on<EventsCategorySelected>(
      (e, emit) => emit(state.copyWith(
        category: e.category,
        clearCategory: e.category == null,
      )),
    );
    on<EventsScopeSelected>((e, emit) => emit(state.copyWith(scope: e.scope)));
    on<EventCreated>(_onCreated);
    on<EventDateFilterChanged>((e, emit) => emit(state.copyWith(dateFilter: e.filter)));
    on<EventLocationChanged>((e, emit) => emit(state.copyWith(locationQuery: e.query)));
    on<EventUpdated>(_onUpdated);
    on<EventJoinedByCode>(_onJoinedByCode);
    on<EventRsvpToggled>(_onRsvp);
    on<EventCancelled>(_onCancelled);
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
      emit(state.copyWith(
        events: [...state.events, created],
        message: 'Event published',
      ));
    } on AppException catch (e) {
      emit(state.copyWith(error: e.message));
    }
  }

  Future<void> _onUpdated(EventUpdated event, Emitter<EventsState> emit) async {
    try {
      final saved = await _repo.updateEvent(event.event);
      emit(state.copyWith(
        events: [for (final e in state.events) e.id == saved.id ? saved : e],
        message: 'Event updated. Attendees have been notified.',
      ));
    } on AppException catch (e) {
      emit(state.copyWith(error: e.message));
    }
  }

  Future<void> _onJoinedByCode(EventJoinedByCode event, Emitter<EventsState> emit) async {
    try {
      final joined = await _repo.joinByInviteCode(event.code);
      final exists = state.events.any((e) => e.id == joined.id);
      emit(state.copyWith(
        events: exists
            ? [for (final e in state.events) e.id == joined.id ? joined : e]
            : [...state.events, joined],
        message: "You're in! See you there.",
      ));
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
        join: join,
      );
      emit(state.copyWith(
        events: [for (final e in state.events) e.id == updated.id ? updated : e],
        message: join ? "You're in! See you there." : 'You left the event.',
      ));
    } on AppException catch (e) {
      emit(state.copyWith(error: e.message));
    }
  }

  Future<void> _onCancelled(EventCancelled event, Emitter<EventsState> emit) async {
    try {
      await _repo.cancelEvent(eventId: event.eventId, userId: event.userId);
      emit(state.copyWith(
        events: [for (final e in state.events) if (e.id != event.eventId) e],
        message: 'Event cancelled',
      ));
    } on AppException catch (e) {
      emit(state.copyWith(error: e.message));
    }
  }
}
