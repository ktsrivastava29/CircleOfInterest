import 'dart:io';
import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/chat_message.dart';
import '../models/circle_event.dart';
import '../models/event_category.dart';
import 'app_repository.dart';

/// Supabase-backed implementation. Schema, RLS and triggers live in
/// supabase/migrations (apply in order). Notifications, attendee counts and
/// capacity checks are enforced by SQL, not by this client.
class SupabaseAppRepository implements AppRepository {
  SupabaseAppRepository(this._client);

  final SupabaseClient _client;

  static const _eventSelect =
      '*, organizer:profiles!organizer_id(name), rsvps(user_id, profiles(name))';

  String? get _uid => _client.auth.currentUser?.id;

  /// Runs [action] and converts backend errors into messages safe to show.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthException catch (e) {
      throw AppException(_authMessage(e));
    } on PostgrestException catch (e) {
      throw AppException(_postgrestMessage(e));
    } on SocketException {
      throw const AppException('No connection. Check your network and try again.');
    } on TimeoutException {
      throw const AppException('The server took too long to respond. Try again.');
    }
  }

  @override
  Future<AppUser?> currentUser() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    return _guard(() async {
      final row = await _client.from('profiles').select().eq('id', user.id).maybeSingle();
      return row == null ? null : _userFromRow(row);
    });
  }

  @override
  Future<AppUser> signIn({required String email, required String password}) =>
      _guard(() async {
        final res = await _client.auth.signInWithPassword(
          email: email.trim(),
          password: password,
        );
        return _loadProfile(res.user!.id);
      });

  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
  }) =>
      _guard(() async {
        final res = await _client.auth.signUp(
          email: email.trim(),
          password: password,
          data: {'name': name.trim()},
        );
        final session = res.session;
        if (session == null) {
          // Email confirmation is on for this project; the profile exists
          // only after the user confirms and signs in.
          throw const AppException('Check your email to confirm your account, then log in.');
        }
        return _loadProfile(res.user!.id);
      });

  @override
  Future<void> signOut() => _guard(() => _client.auth.signOut());

  @override
  Future<AppUser> updateProfile({
    required String userId,
    required String name,
    required String bio,
  }) =>
      _guard(() async {
        final row = await _client
            .from('profiles')
            .update({'name': name.trim(), 'bio': bio.trim()})
            .eq('id', userId)
            .select()
            .single();
        return _userFromRow(row);
      });

  @override
  Future<List<CircleEvent>> fetchEvents() => _guard(() async {
        final rows = await _client.from('events').select(_eventSelect).order('starts_at');
        return [for (final r in rows) _eventFromRow(r)];
      });

  @override
  Future<CircleEvent> createEvent(CircleEvent event) => _guard(() async {
        final row = await _client
            .from('events')
            .insert({
              'organizer_id': _requireUid(),
              'title': event.title,
              'description': event.description,
              'category': event.category.name,
              'starts_at': event.startsAt.toUtc().toIso8601String(),
              'location': event.location,
              'privacy': event.privacy.name,
              'capacity': event.capacity,
            })
            .select(_eventSelect)
            .single();
        return _eventFromRow(row);
      });

  @override
  Future<CircleEvent> setRsvp({
    required String eventId,
    required String userId,
    required bool join,
  }) =>
      _guard(() async {
        if (join) {
          await _client.from('rsvps').insert({'event_id': eventId, 'user_id': userId});
        } else {
          await _client.from('rsvps').delete().eq('event_id', eventId).eq('user_id', userId);
        }
        final row = await _client.from('events').select(_eventSelect).eq('id', eventId).single();
        return _eventFromRow(row);
      });

  @override
  Future<CircleEvent> updateEvent(CircleEvent event) => _guard(() async {
        final row = await _client
            .from('events')
            .update({
              'title': event.title,
              'description': event.description,
              'category': event.category.name,
              'starts_at': event.startsAt.toUtc().toIso8601String(),
              'location': event.location,
              'capacity': event.capacity,
            })
            .eq('id', event.id)
            .select(_eventSelect)
            .single();
        return _eventFromRow(row);
      });

  @override
  Future<CircleEvent> joinByInviteCode(String code) => _guard(() async {
        final eventId = await _client.rpc('join_by_code', params: {'p_code': code.trim()});
        final row = await _client.from('events').select(_eventSelect).eq('id', eventId as String).single();
        return _eventFromRow(row);
      });

  @override
  Future<String?> inviteCode(String eventId) => _guard(() async {
        final row = await _client
            .from('event_invites')
            .select('code')
            .eq('event_id', eventId)
            .maybeSingle();
        return row?['code'] as String?;
      });

  @override
  Future<AppUser?> profile(String userId) => _guard(() async {
        final row = await _client.from('profiles').select().eq('id', userId).maybeSingle();
        return row == null ? null : _userFromRow(row);
      });

  @override
  Future<void> cancelEvent({required String eventId, required String userId}) =>
      _guard(() => _client.rpc('cancel_event', params: {'p_event_id': eventId}));

  @override
  Future<List<ChatMessage>> messages(String eventId) => _guard(() async {
        final rows = await _client
            .from('messages')
            .select('*, sender:profiles!sender_id(name)')
            .eq('event_id', eventId)
            .order('sent_at');
        return [for (final r in rows) _messageFromRow(r)];
      });

  @override
  Stream<List<ChatMessage>> watchMessages(String eventId) {
    // Realtime tells us *something* changed; we reload the joined history so
    // sender names come through. Errors are surfaced to the cubit via the stream.
    return _client
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('event_id', eventId)
        .order('sent_at')
        .asyncMap((_) => messages(eventId));
  }

  @override
  Future<ChatMessage> sendMessage(ChatMessage message) => _guard(() async {
        final row = await _client
            .from('messages')
            .insert({
              'event_id': message.eventId,
              'sender_id': _requireUid(),
              'text': message.text,
            })
            .select('*, sender:profiles!sender_id(name)')
            .single();
        return _messageFromRow(row);
      });

  @override
  Future<List<AppNotification>> notifications(String userId) => _guard(() async {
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
      });

  @override
  Future<void> markAllNotificationsRead(String userId) => _guard(() => _client
      .from('notifications')
      .update({'read': true})
      .eq('user_id', userId)
      .eq('read', false));

  // ------------------------------------------------------------------ helpers

  String _requireUid() {
    final id = _uid;
    if (id == null) throw const AppException('Please log in again.');
    return id;
  }

  Future<AppUser> _loadProfile(String id) async {
    final row = await _client.from('profiles').select().eq('id', id).single();
    return _userFromRow(row);
  }

  AppUser _userFromRow(Map<String, dynamic> row) => AppUser(
        id: row['id'] as String,
        name: row['name'] as String,
        email: (row['email'] as String?) ?? _client.auth.currentUser?.email ?? '',
        bio: (row['bio'] as String?) ?? '',
      );

  ChatMessage _messageFromRow(Map<String, dynamic> r) => ChatMessage(
        id: r['id'] as String,
        eventId: r['event_id'] as String,
        senderId: r['sender_id'] as String,
        senderName: (r['sender'] as Map?)?['name'] as String? ?? 'Member',
        text: r['text'] as String,
        sentAt: DateTime.parse(r['sent_at'] as String).toLocal(),
      );

  CircleEvent _eventFromRow(Map<String, dynamic> row) {
    final attendees = <String, String>{};
    for (final r in (row['rsvps'] as List? ?? const [])) {
      final m = r as Map<String, dynamic>;
      attendees[m['user_id'] as String] = (m['profiles'] as Map?)?['name'] as String? ?? 'Member';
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

  String _authMessage(AuthException e) {
    final msg = e.message.toLowerCase();
    if (msg.contains('invalid login')) return 'Wrong email or password.';
    if (msg.contains('already registered')) return 'An account with this email already exists.';
    if (msg.contains('password')) return 'Password must be at least 6 characters.';
    return e.message;
  }

  String _postgrestMessage(PostgrestException e) {
    // Messages raised with RAISE EXCEPTION in our SQL are user-facing.
    final msg = e.message;
    if (msg.contains('This event is full')) return 'This event is full.';
    if (msg.contains('Only the host')) return 'Only the host can cancel this event.';
    if (msg.contains('no longer exists')) return 'This event no longer exists.';
    if (msg.contains('invite code is not valid')) return 'That invite code is not valid.';
    if (msg.contains('Capacity cannot be below')) {
      return 'Capacity cannot be lower than the number of people already going.';
    }
    if (e.code == '23505') return "You've already joined this event.";
    if (e.code == '42501') return "You don't have permission to do that.";
    return 'Something went wrong. Please try again.';
  }
}
