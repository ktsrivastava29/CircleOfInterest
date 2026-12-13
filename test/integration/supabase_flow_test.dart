// End-to-end checks against a running local Supabase stack (`supabase start`).
// Run:  flutter test test/integration
// These create real users and events in the local database; reset with
// `supabase db reset` whenever you want a clean slate.
import 'dart:async';

import 'package:circle_of_interest/config/app_config.dart';
import 'package:circle_of_interest/data/models/chat_message.dart';
import 'package:circle_of_interest/data/models/circle_event.dart';
import 'package:circle_of_interest/data/models/event_category.dart';
import 'package:circle_of_interest/data/repositories/app_repository.dart';
import 'package:circle_of_interest/data/repositories/supabase_app_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

SupabaseAppRepository _repoFor(SupabaseClient client) => SupabaseAppRepository(client);

SupabaseClient _newClient() => SupabaseClient(
      AppConfig.supabaseUrl,
      AppConfig.supabaseAnonKey,
      authOptions: FlutterAuthClientOptions(
        localStorage: const EmptyLocalStorage(),
        autoRefreshToken: false,
        authFlowType: AuthFlowType.implicit,
      ),
    );

CircleEvent _draft({
  required String title,
  EventPrivacy privacy = EventPrivacy.public,
  int capacity = 10,
}) =>
    CircleEvent(
      id: '',
      title: title,
      description: 'Integration test event',
      category: EventCategory.bookClub,
      startsAt: DateTime.now().add(const Duration(days: 3)),
      location: 'Library',
      organizerId: '',
      organizerName: '',
      privacy: privacy,
      capacity: capacity,
    );

void main() {
  final stamp = DateTime.now().microsecondsSinceEpoch;

  late AppRepository host;
  late AppRepository guest;
  late AppRepository stranger;
  late String hostId;
  late String guestId;
  late String strangerId;

  setUpAll(() async {
    host = _repoFor(_newClient());
    guest = _repoFor(_newClient());
    stranger = _repoFor(_newClient());

    final h = await host.signUp(name: 'Host $stamp', email: 'host$stamp@test.dev', password: 'secret123');
    final g = await guest.signUp(name: 'Guest $stamp', email: 'guest$stamp@test.dev', password: 'secret123');
    final s = await stranger.signUp(name: 'Stranger $stamp', email: 'stranger$stamp@test.dev', password: 'secret123');
    hostId = h.id;
    guestId = g.id;
    strangerId = s.id;
  });

  test('wrong password gives a user-facing error', () async {
    final c = _newClient();
    await expectLater(
      _repoFor(c).signIn(email: 'nobody$stamp@test.dev', password: 'bad-pass'),
      throwsA(isA<AppException>().having((e) => e.message, 'message', 'Wrong email or password.')),
    );
  });

  test('host creates public event; guest sees and joins it', () async {
    final event = await host.createEvent(_draft(title: 'Public book club $stamp'));
    expect(event.organizerId, hostId);

    final visible = await guest.fetchEvents();
    expect(visible.map((e) => e.id), contains(event.id));

    final joined = await guest.setRsvp(eventId: event.id, userId: guestId, join: true);
    expect(joined.isJoined(guestId), isTrue);
    expect(joined.attendees.containsKey(guestId), isTrue);

    final afterHostSees = (await host.fetchEvents()).firstWhere((e) => e.id == event.id);
    expect(afterHostSees.isJoined(guestId), isTrue);
  });

  test('private event is hidden from strangers', () async {
    final secret = await host.createEvent(_draft(title: 'Private circle $stamp', privacy: EventPrivacy.private));

    final strangerSees = await stranger.fetchEvents();
    expect(strangerSees.map((e) => e.id), isNot(contains(secret.id)));

    final guestSees = await guest.fetchEvents();
    expect(guestSees.map((e) => e.id), isNot(contains(secret.id)),
        reason: 'guest is not invited yet');
  });

  test('capacity is enforced by the server', () async {
    final tiny = await host.createEvent(_draft(title: 'Tiny $stamp', capacity: 1));
    await guest.setRsvp(eventId: tiny.id, userId: guestId, join: true);

    await expectLater(
      stranger.setRsvp(eventId: tiny.id, userId: strangerId, join: true),
      throwsA(isA<AppException>().having((e) => e.message, 'message', 'This event is full.')),
    );
  });

  test('chat: a message from the host reaches the guest in realtime', () async {
    final event = await host.createEvent(_draft(title: 'Chat event $stamp'));
    await guest.setRsvp(eventId: event.id, userId: guestId, join: true);

    final received = Completer<List<ChatMessage>>();
    final ready = Completer<void>();
    final sub = guest.watchMessages(event.id).listen((list) {
      if (!ready.isCompleted) ready.complete();
      if (list.any((m) => m.text == 'hello from host') && !received.isCompleted) {
        received.complete(list);
      }
    });
    addTearDown(sub.cancel);
    // Wait for the first snapshot so the realtime subscription is live
    // before the host writes.
    await ready.future.timeout(const Duration(seconds: 15));
    await Future<void>.delayed(const Duration(seconds: 2));

    await host.sendMessage(ChatMessage(
      id: '',
      eventId: event.id,
      senderId: hostId,
      senderName: 'Host',
      text: 'hello from host',
      sentAt: DateTime.now(),
    ));

    final list = await received.future.timeout(const Duration(seconds: 15));
    expect(list.last.text, 'hello from host');
    expect(list.last.senderName, isNotEmpty);
  });

  test('stranger cannot read chat of a private event', () async {
    final event = await host.createEvent(_draft(title: 'Secret chat $stamp', privacy: EventPrivacy.private));
    await host.sendMessage(ChatMessage(
      id: '',
      eventId: event.id,
      senderId: hostId,
      senderName: 'Host',
      text: 'secret',
      sentAt: DateTime.now(),
    ));
    expect(await stranger.messages(event.id), isEmpty);
  });

  test('joining notifies the host', () async {
    final event = await host.createEvent(_draft(title: 'Notify $stamp'));
    await guest.setRsvp(eventId: event.id, userId: guestId, join: true);

    final items = await host.notifications(hostId);
    expect(items.any((n) => n.kind.name == 'rsvp' && n.eventId == event.id), isTrue);
  });

  test('only the host can cancel; cancel notifies attendees', () async {
    final event = await host.createEvent(_draft(title: 'Cancel me $stamp'));
    await guest.setRsvp(eventId: event.id, userId: guestId, join: true);

    await expectLater(
      guest.cancelEvent(eventId: event.id, userId: guestId),
      throwsA(isA<AppException>()),
    );

    await host.cancelEvent(eventId: event.id, userId: hostId);
    final remaining = await guest.fetchEvents();
    expect(remaining.map((e) => e.id), isNot(contains(event.id)));

    final notes = await guest.notifications(guestId);
    expect(notes.any((n) => n.kind.name == 'cancelled' && n.eventId == event.id), isTrue);
  });
}
