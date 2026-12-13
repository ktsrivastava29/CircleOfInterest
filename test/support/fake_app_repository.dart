import 'dart:async';

import 'package:circle_of_interest/data/models/app_notification.dart';
import 'package:circle_of_interest/data/models/app_user.dart';
import 'package:circle_of_interest/data/models/chat_message.dart';
import 'package:circle_of_interest/data/models/circle_event.dart';
import 'package:circle_of_interest/data/models/event_category.dart';
import 'package:circle_of_interest/data/repositories/app_repository.dart';

/// In-memory repository for widget tests. Not used by the app.
class FakeAppRepository implements AppRepository {
  FakeAppRepository() {
    _users['demo-user'] = const AppUser(
      id: 'demo-user',
      name: 'Demo User',
      email: 'demo@circle.app',
      bio: 'Testing',
    );
    _passwords['demo@circle.app'] = 'password123';
    _events.add(CircleEvent(
      id: 'e1',
      title: 'Sunday Mystery Book Club',
      description: 'Read a mystery, talk about it over tea.',
      category: EventCategory.bookClub,
      startsAt: DateTime.now().add(const Duration(days: 2)),
      location: 'Central Library',
      organizerId: 'organizer',
      organizerName: 'Asha',
      privacy: EventPrivacy.public,
      capacity: 12,
    ));
  }

  final _users = <String, AppUser>{};
  final _passwords = <String, String>{};
  final _events = <CircleEvent>[];
  final _messages = <String, List<ChatMessage>>{};
  final _controllers = <String, StreamController<List<ChatMessage>>>{};
  String? _current;

  @override
  Future<AppUser?> currentUser() async => _current == null ? null : _users[_current];

  @override
  Future<AppUser> signIn({required String email, required String password}) async {
    if (_passwords[email] != password) {
      throw const AppException('Wrong email or password.');
    }
    final user = _users.values.firstWhere((u) => u.email == email);
    _current = user.id;
    return user;
  }

  @override
  Future<AppUser> signUp({required String name, required String email, required String password}) async {
    final id = 'u${_users.length + 1}';
    final user = AppUser(id: id, name: name, email: email);
    _users[id] = user;
    _passwords[email] = password;
    _current = id;
    return user;
  }

  @override
  Future<void> signOut() async => _current = null;

  @override
  Future<AppUser> updateProfile({required String userId, required String name, required String bio}) async {
    final updated = _users[userId]!.copyWith(name: name, bio: bio);
    _users[userId] = updated;
    return updated;
  }

  @override
  Future<List<CircleEvent>> fetchEvents() async => List.of(_events);

  @override
  Future<CircleEvent> createEvent(CircleEvent event) async {
    final created = event.copyWith(id: 'e${_events.length + 1}');
    _events.add(created);
    return created;
  }

  @override
  Future<CircleEvent> setRsvp({required String eventId, required String userId, required bool join}) async {
    final i = _events.indexWhere((e) => e.id == eventId);
    final e = _events[i];
    final attendees = Map<String, String>.of(e.attendees);
    if (join) {
      attendees[userId] = _users[userId]?.name ?? 'Member';
    } else {
      attendees.remove(userId);
    }
    final updated = e.copyWith(attendees: attendees);
    _events[i] = updated;
    return updated;
  }

  @override
  Future<void> cancelEvent({required String eventId, required String userId}) async {
    _events.removeWhere((e) => e.id == eventId);
  }

  @override
  Future<List<ChatMessage>> messages(String eventId) async => List.of(_messages[eventId] ?? const []);

  @override
  Stream<List<ChatMessage>> watchMessages(String eventId) {
    final c = _controllers.putIfAbsent(eventId, () => StreamController.broadcast());
    Future.microtask(() => c.add(List.of(_messages[eventId] ?? const [])));
    return c.stream;
  }

  @override
  Future<ChatMessage> sendMessage(ChatMessage message) async {
    final saved = message.copyWith(id: 'm${DateTime.now().microsecondsSinceEpoch}');
    final list = _messages.putIfAbsent(message.eventId, () => []);
    list.add(saved);
    _controllers[message.eventId]?.add(List.of(list));
    return saved;
  }

  @override
  Future<List<AppNotification>> notifications(String userId) async => const [];

  @override
  Future<void> markAllNotificationsRead(String userId) async {}
}
