import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/chat_message.dart';
import '../models/circle_event.dart';
import '../models/event_category.dart';
import 'app_repository.dart';

/// Supabase-backed implementation. Apply supabase/migrations (in order) to the project
/// first. Notifications and attendee bookkeeping are handled by SQL triggers
/// and the cancel_event function defined there.
class SupabaseAppRepository implements AppRepository {
  SupabaseAppRepository(this._client);

  final SupabaseClient _client;

  String? get _uid => _client.auth.currentUser?.id;

  @override
  Future<AppUser?> currentUser() async {
    final session = _client.auth.currentUser;
    if (session == null) return null;
    final row = await _client.from('profiles').select().eq('id', session.id).maybeSingle();
    return row == null ? null : _userFromRow(row);
  }

  @override
  Future<AppUser> signIn({required String email, required String password}) async {
    try {
      final res = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final id = res.user!.id;
      final row = await _client.from('profiles').select().eq('id', id).single();
      return _userFromRow(row);
    } on AuthException catch (e) {
      throw AppException(e.message);
    }
  }

  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final res = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'name': name.trim()},
      );
      final id = res.user!.id;
      final row = await _client.from('profiles').select().eq('id', id).single();
      return _userFromRow(row);
    } on AuthException catch (e) {
      throw AppException(e.message);
    }
  }

  @override
  Future<void> signOut() => _client.auth.signOut();

  @override
  Future<AppUser> updateProfile({
    required String userId,
    required String name,
    required String bio,
  }) async {
    final row = await _client
        .from('profiles')
        .update({'name': name.trim(), 'bio': bio.trim()})
        .eq('id', userId)
        .select()
        .single();
    return _userFromRow(row);
  }

  @override
  Future<List<CircleEvent>> fetchEvents() async {
    final rows = await _client
        .from('events')
        .select('*, organizer:profiles!organizer_id(name), rsvps(user_id, profiles(name))')
        .order('starts_at');
    return [for (final r in rows) _eventFromRow(r)];
  }

  @override
  Future<CircleEvent> createEvent(CircleEvent event) async {
    final row = await _client
        .from('events')
        .insert({
          'organizer_id': _uid,
          'title': event.title,
          'description': event.description,
          'category': event.category.name,
          'starts_at': event.startsAt.toUtc().toIso8601String(),
          'location': event.location,
          'privacy': event.privacy.name,
          'capacity': event.capacity,
        })
        .select('*, organizer:profiles!organizer_id(name), rsvps(user_id, profiles(name))')
        .single();
    return _eventFromRow(row);
  }

  @override
  Future<CircleEvent> setRsvp({
    required String eventId,
    required String userId,
    required bool join,
  }) async {
    if (join) {
      await _client.from('rsvps').insert({'event_id': eventId, 'user_id': userId});
    } else {
      await _client.from('rsvps').delete().eq('event_id', eventId).eq('user_id', userId);
    }
    final row = await _client
        .from('events')
        .select('*, organizer:profiles!organizer_id(name), rsvps(user_id, profiles(name))')
        .eq('id', eventId)
        .single();
    return _eventFromRow(row);
  }

  @override
  Future<void> cancelEvent({required String eventId, required String userId}) async {
    await _client.rpc('cancel_event', params: {'p_event_id': eventId});
  }

  @override
  Future<List<ChatMessage>> messages(String eventId) async {
    final rows = await _client
        .from('messages')
        .select('*, sender:profiles!sender_id(name)')
        .eq('event_id', eventId)
        .order('sent_at');
    return [
      for (final r in rows)
        ChatMessage(
          id: r['id'] as String,
          eventId: r['event_id'] as String,
          senderId: r['sender_id'] as String,
          senderName: (r['sender'] as Map?)?['name'] as String? ?? 'Member',
          text: r['text'] as String,
          sentAt: DateTime.parse(r['sent_at'] as String).toLocal(),
        ),
    ];
  }

  @override
  Future<ChatMessage> sendMessage(ChatMessage message) async {
    final row = await _client
        .from('messages')
        .insert({
          'event_id': message.eventId,
          'sender_id': message.senderId,
          'text': message.text,
          'sent_at': message.sentAt.toUtc().toIso8601String(),
        })
        .select('*, sender:profiles!sender_id(name)')
        .single();
    return ChatMessage(
      id: row['id'] as String,
      eventId: message.eventId,
      senderId: message.senderId,
      senderName: (row['sender'] as Map?)?['name'] as String? ?? message.senderName,
      text: message.text,
      sentAt: message.sentAt,
    );
  }

  @override
  Future<List<AppNotification>> notifications(String userId) async {
    final rows = await _client
        .from('notifications')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(100);
    return [
      for (final r in rows)
        AppNotification(
          id: r['id'] as String,
          kind: NotificationKind.values.byName(r['kind'] as String),
          title: r['title'] as String,
          body: r['body'] as String,
          createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
          eventId: r['event_id'] as String?,
          read: r['read'] as bool,
        ),
    ];
  }

  @override
  Future<void> markAllNotificationsRead(String userId) => _client
      .from('notifications')
      .update({'read': true})
      .eq('user_id', userId)
      .eq('read', false);

  AppUser _userFromRow(Map<String, dynamic> row) => AppUser(
        id: row['id'] as String,
        name: row['name'] as String,
        email: (row['email'] as String?) ?? _client.auth.currentUser?.email ?? '',
        bio: (row['bio'] as String?) ?? '',
      );

  CircleEvent _eventFromRow(Map<String, dynamic> row) {
    final attendees = <String, String>{};
    for (final r in (row['rsvps'] as List? ?? const [])) {
      final m = r as Map<String, dynamic>;
      attendees[m['user_id'] as String] =
          (m['profiles'] as Map?)?['name'] as String? ?? 'Member';
    }
    return CircleEvent(
      id: row['id'] as String,
      title: row['title'] as String,
      description: row['description'] as String,
      category: EventCategory.values.byName(row['category'] as String),
      startsAt: DateTime.parse(row['starts_at'] as String).toLocal(),
      location: row['location'] as String,
      organizerId: row['organizer_id'] as String,
      organizerName: (row['organizer'] as Map?)?['name'] as String? ?? 'Host',
      privacy: EventPrivacy.values.byName(row['privacy'] as String),
      capacity: row['capacity'] as int,
      attendees: attendees,
    );
  }
}
