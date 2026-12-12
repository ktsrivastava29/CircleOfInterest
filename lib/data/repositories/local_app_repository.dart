import 'package:sqflite/sqflite.dart';

import '../../core/security/password_hasher.dart';
import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/chat_message.dart';
import '../models/circle_event.dart';
import '../models/event_category.dart';
import 'app_repository.dart';

/// Fully offline implementation backed by the local SQLite database.
class LocalAppRepository implements AppRepository {
  LocalAppRepository(this._db);

  final Database _db;
  int _seq = 0;

  String _newId(String prefix) =>
      '$prefix${DateTime.now().microsecondsSinceEpoch}${_seq++}';

  static String _normEmail(String email) => email.trim().toLowerCase();

  // ------------------------------------------------------------------ auth

  @override
  Future<AppUser?> currentUser() async {
    final rows = await _db.rawQuery(
      'SELECT u.* FROM session s JOIN users u ON u.id = s.user_id WHERE s.id = 1',
    );
    return rows.isEmpty ? null : _userFromRow(rows.first);
  }

  @override
  Future<AppUser> signIn({required String email, required String password}) async {
    final rows = await _db.query(
      'users',
      where: 'email = ?',
      whereArgs: [_normEmail(email)],
      limit: 1,
    );
    const wrong = AppException('Wrong email or password.');
    if (rows.isEmpty) throw wrong;
    final row = rows.first;
    final ok = PasswordHasher.verify(
      password,
      row['salt'] as String,
      row['password_hash'] as String,
    );
    if (!ok) throw wrong;
    final user = _userFromRow(row);
    await _setSession(user.id);
    return user;
  }

  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final key = _normEmail(email);
    if (password.length < 6) {
      throw const AppException('Password must be at least 6 characters.');
    }
    final taken = await _db.query('users', columns: ['id'], where: 'email = ?', whereArgs: [key], limit: 1);
    if (taken.isNotEmpty) {
      throw const AppException('An account with this email already exists.');
    }

    final id = _newId('u');
    final salt = PasswordHasher.newSalt();
    final now = DateTime.now();
    await _db.transaction((txn) async {
      await txn.insert('users', {
        'id': id,
        'name': name.trim(),
        'email': key,
        'bio': '',
        'password_hash': PasswordHasher.hash(password, salt),
        'salt': salt,
        'created_at': now.millisecondsSinceEpoch,
      });
      await _notify(
        txn,
        userId: id,
        kind: NotificationKind.welcome,
        title: 'Welcome to CircleOfInterest',
        body: 'Browse events near your interests or host your own circle.',
      );
    });
    await _setSession(id);
    return AppUser(id: id, name: name.trim(), email: key);
  }

  @override
  Future<void> signOut() => _db.delete('session');

  @override
  Future<AppUser> updateProfile({
    required String userId,
    required String name,
    required String bio,
  }) async {
    await _db.update(
      'users',
      {'name': name.trim(), 'bio': bio.trim()},
      where: 'id = ?',
      whereArgs: [userId],
    );
    final rows = await _db.query('users', where: 'id = ?', whereArgs: [userId], limit: 1);
    return _userFromRow(rows.first);
  }

  Future<void> _setSession(String userId) => _db.insert(
        'session',
        {'id': 1, 'user_id': userId},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  // ---------------------------------------------------------------- events

  @override
  Future<List<CircleEvent>> fetchEvents() async {
    final rows = await _db.rawQuery(
      'SELECT e.*, u.name AS organizer_name FROM events e '
      'JOIN users u ON u.id = e.organizer_id ORDER BY e.starts_at ASC',
    );
    final rsvps = await _db.rawQuery(
      'SELECT r.event_id, r.user_id, u.name FROM rsvps r JOIN users u ON u.id = r.user_id',
    );
    final attendees = <String, Map<String, String>>{};
    for (final r in rsvps) {
      attendees.putIfAbsent(r['event_id'] as String, () => {})[r['user_id'] as String] =
          r['name'] as String;
    }
    return [
      for (final row in rows) _eventFromRow(row, attendees[row['id'] as String] ?? const {}),
    ];
  }

  @override
  Future<CircleEvent> createEvent(CircleEvent event) async {
    if (event.capacity < 1) throw const AppException('Capacity must be at least 1.');
    final id = _newId('e');
    await _db.insert('events', {
      'id': id,
      'organizer_id': event.organizerId,
      'title': event.title,
      'description': event.description,
      'category': event.category.name,
      'starts_at': event.startsAt.millisecondsSinceEpoch,
      'location': event.location,
      'privacy': event.privacy.name,
      'capacity': event.capacity,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
    return _eventById(id);
  }

  @override
  Future<CircleEvent> setRsvp({
    required String eventId,
    required String userId,
    required bool join,
  }) async {
    final ev = await _eventById(eventId);
    if (ev.isHosted(userId)) throw const AppException("You're hosting this event.");

    await _db.transaction((txn) async {
      if (join) {
        if (ev.isJoined(userId)) return;
        if (ev.isFull) throw const AppException('This event is full.');
        await txn.insert('rsvps', {
          'event_id': eventId,
          'user_id': userId,
          'created_at': DateTime.now().millisecondsSinceEpoch,
        });
        final name = await _userName(txn, userId);
        await _notify(
          txn,
          userId: ev.organizerId,
          kind: NotificationKind.rsvp,
          title: '$name is going',
          body: ev.title,
          eventId: eventId,
        );
      } else {
        await txn.delete(
          'rsvps',
          where: 'event_id = ? AND user_id = ?',
          whereArgs: [eventId, userId],
        );
      }
    });
    return _eventById(eventId);
  }

  @override
  Future<void> cancelEvent({required String eventId, required String userId}) async {
    final ev = await _eventById(eventId);
    if (!ev.isHosted(userId)) throw const AppException('Only the host can cancel this event.');
    await _db.transaction((txn) async {
      for (final attendeeId in ev.attendees.keys) {
        await _notify(
          txn,
          userId: attendeeId,
          kind: NotificationKind.cancelled,
          title: 'Event cancelled',
          body: '${ev.title} has been cancelled by ${ev.organizerName}.',
          eventId: eventId,
        );
      }
      await txn.delete('events', where: 'id = ?', whereArgs: [eventId]);
    });
  }

  Future<CircleEvent> _eventById(String id) async {
    final rows = await _db.rawQuery(
      'SELECT e.*, u.name AS organizer_name FROM events e '
      'JOIN users u ON u.id = e.organizer_id WHERE e.id = ?',
      [id],
    );
    if (rows.isEmpty) throw const AppException('This event no longer exists.');
    final rsvps = await _db.rawQuery(
      'SELECT r.user_id, u.name FROM rsvps r JOIN users u ON u.id = r.user_id WHERE r.event_id = ?',
      [id],
    );
    return _eventFromRow(rows.first, {
      for (final r in rsvps) r['user_id'] as String: r['name'] as String,
    });
  }

  CircleEvent _eventFromRow(Map<String, Object?> row, Map<String, String> attendees) {
    return CircleEvent(
      id: row['id'] as String,
      title: row['title'] as String,
      description: row['description'] as String,
      category: EventCategory.values.byName(row['category'] as String),
      startsAt: DateTime.fromMillisecondsSinceEpoch(row['starts_at'] as int),
      location: row['location'] as String,
      organizerId: row['organizer_id'] as String,
      organizerName: row['organizer_name'] as String,
      privacy: EventPrivacy.values.byName(row['privacy'] as String),
      capacity: row['capacity'] as int,
      attendees: attendees,
    );
  }

  // ------------------------------------------------------------------ chat

  @override
  Future<List<ChatMessage>> messages(String eventId) async {
    final rows = await _db.rawQuery(
      'SELECT m.*, u.name AS sender_name FROM messages m '
      'JOIN users u ON u.id = m.sender_id WHERE m.event_id = ? ORDER BY m.sent_at ASC',
      [eventId],
    );
    return [
      for (final r in rows)
        ChatMessage(
          id: r['id'] as String,
          eventId: r['event_id'] as String,
          senderId: r['sender_id'] as String,
          senderName: r['sender_name'] as String,
          text: r['text'] as String,
          sentAt: DateTime.fromMillisecondsSinceEpoch(r['sent_at'] as int),
        ),
    ];
  }

  @override
  Future<ChatMessage> sendMessage(ChatMessage message) async {
    final ev = await _eventById(message.eventId);
    if (!(ev.isHosted(message.senderId) || ev.isJoined(message.senderId))) {
      throw const AppException('Join this event to take part in the chat.');
    }
    final id = _newId('m');
    await _db.insert('messages', {
      'id': id,
      'event_id': message.eventId,
      'sender_id': message.senderId,
      'text': message.text,
      'sent_at': message.sentAt.millisecondsSinceEpoch,
    });
    return message.copyWith(id: id);
  }

  // ----------------------------------------------------------- notifications

  @override
  Future<List<AppNotification>> notifications(String userId) async {
    final rows = await _db.query(
      'notifications',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
      limit: 100,
    );
    return [
      for (final r in rows)
        AppNotification(
          id: r['id'] as String,
          kind: NotificationKind.values.byName(r['kind'] as String),
          title: r['title'] as String,
          body: r['body'] as String,
          createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int),
          eventId: r['event_id'] as String?,
          read: (r['read'] as int) == 1,
        ),
    ];
  }

  @override
  Future<void> markAllNotificationsRead(String userId) => _db.update(
        'notifications',
        {'read': 1},
        where: 'user_id = ? AND read = 0',
        whereArgs: [userId],
      );

  Future<void> _notify(
    DatabaseExecutor db, {
    required String userId,
    required NotificationKind kind,
    required String title,
    required String body,
    String? eventId,
  }) =>
      db.insert('notifications', {
        'id': _newId('n'),
        'user_id': userId,
        'kind': kind.name,
        'title': title,
        'body': body,
        'event_id': eventId,
        'created_at': DateTime.now().millisecondsSinceEpoch,
        'read': 0,
      });

  Future<String> _userName(DatabaseExecutor db, String userId) async {
    final rows = await db.query('users', columns: ['name'], where: 'id = ?', whereArgs: [userId], limit: 1);
    return rows.isEmpty ? 'Someone' : rows.first['name'] as String;
  }

  AppUser _userFromRow(Map<String, Object?> row) => AppUser(
        id: row['id'] as String,
        name: row['name'] as String,
        email: row['email'] as String,
        bio: row['bio'] as String,
      );
}
