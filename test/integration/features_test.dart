// Live checks for invites, edits and attendee alerts against the local stack.
// Run: flutter test test/integration/features_test.dart
import 'package:circle_of_interest/config/app_config.dart';
import 'package:circle_of_interest/data/models/circle_event.dart';
import 'package:circle_of_interest/data/models/event_category.dart';
import 'package:circle_of_interest/data/repositories/app_repository.dart';
import 'package:circle_of_interest/data/repositories/supabase_app_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
      description: 'Feature test event',
      category: EventCategory.workshop,
      startsAt: DateTime.now().add(const Duration(days: 4)),
      location: 'Community hall',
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

  setUpAll(() async {
    host = SupabaseAppRepository(_newClient());
    guest = SupabaseAppRepository(_newClient());
    stranger = SupabaseAppRepository(_newClient());
    hostId = (await host.signUp(name: 'Host $stamp', email: 'fhost$stamp@test.dev', password: 'secret123')).id;
    guestId = (await guest.signUp(name: 'Guest $stamp', email: 'fguest$stamp@test.dev', password: 'secret123')).id;
    await stranger.signUp(name: 'Stranger $stamp', email: 'fstranger$stamp@test.dev', password: 'secret123');
  });

  test('private event: host gets a code, strangers cannot see it, code joins', () async {
    final secret = await host.createEvent(_draft(title: 'Invite $stamp', privacy: EventPrivacy.private));

    final code = await host.inviteCode(secret.id);
    expect(code, isNotNull);
    expect(code!.length, 8);

    expect((await stranger.fetchEvents()).map((e) => e.id), isNot(contains(secret.id)));
    expect(await guest.inviteCode(secret.id), isNull, reason: 'only the host can read the code');

    final joined = await guest.joinByInviteCode(code.toLowerCase());
    expect(joined.id, secret.id);
    expect(joined.isJoined(guestId), isTrue);
    expect((await guest.fetchEvents()).map((e) => e.id), contains(secret.id));
  });

  test('wrong invite code gives a friendly error', () async {
    await expectLater(
      stranger.joinByInviteCode('NOPE0000'),
      throwsA(isA<AppException>().having((e) => e.message, 'message', 'That invite code is not valid.')),
    );
  });

  test('host edits an event; attendees get an "updated" alert', () async {
    final event = await host.createEvent(_draft(title: 'Edit me $stamp'));
    await guest.setRsvp(eventId: event.id, userId: guestId, join: true);

    final updated = await host.updateEvent(CircleEvent(
      id: event.id,
      title: 'Edited $stamp',
      description: event.description,
      category: event.category,
      startsAt: event.startsAt.add(const Duration(hours: 2)),
      location: 'New place',
      organizerId: event.organizerId,
      organizerName: event.organizerName,
      privacy: event.privacy,
      capacity: 12,
    ));
    expect(updated.title, 'Edited $stamp');
    expect(updated.location, 'New place');

    final notes = await guest.notifications(guestId);
    expect(notes.any((n) => n.kind.name == 'updated' && n.eventId == event.id), isTrue);
  });

  test('capacity cannot drop below people already going', () async {
    final event = await host.createEvent(_draft(title: 'Full $stamp', capacity: 5));
    await guest.setRsvp(eventId: event.id, userId: guestId, join: true);
    final strangerId = (await stranger.currentUser())!.id;
    await stranger.setRsvp(eventId: event.id, userId: strangerId, join: true);

    await expectLater(
      host.updateEvent(CircleEvent(
        id: event.id,
        title: event.title,
        description: event.description,
        category: event.category,
        startsAt: event.startsAt,
        location: event.location,
        organizerId: event.organizerId,
        organizerName: event.organizerName,
        privacy: event.privacy,
        capacity: 1,
      )),
      throwsA(isA<AppException>().having((e) => e.message, 'message', contains('lower than'))),
    );
  });

  test('host profile is readable by other members', () async {
    final p = await guest.profile(hostId);
    expect(p, isNotNull);
    expect(p!.id, hostId);
  });
}
