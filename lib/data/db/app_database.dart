import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../core/security/password_hasher.dart';

/// Opens the local SQLite database and creates + seeds it on first run.
abstract final class AppDatabase {
  static const _fileName = 'circle_of_interest.db';
  /// Schema version = number of entries in [_migrations].
  /// Never edit an existing entry once released; append a new one instead.
  static int get version => _migrations.length;

  static Future<Database> open({String? overridePath}) async {
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final String path;
    if (overridePath != null) {
      path = overridePath;
    } else {
      final dir = await databaseFactory.getDatabasesPath();
      path = p.join(dir, _fileName);
    }

    return databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: version,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, _) async {
          await _runMigrations(db, from: 0, to: version);
          await _seed(db);
        },
        onUpgrade: (db, oldVersion, newVersion) =>
            _runMigrations(db, from: oldVersion, to: newVersion),
        onDowngrade: (db, oldVersion, newVersion) async {
          throw StateError(
            'Database schema v$oldVersion is newer than this app (v$newVersion). '
            'Update the app or delete the local database.',
          );
        },
      ),
    );
  }

  static Future<void> _runMigrations(
    Database db, {
    required int from,
    required int to,
  }) async {
    // Plain execute, not batch: onCreate/onUpgrade already run inside the
    // open transaction, and a nested batch can deadlock.
    for (var v = from; v < to; v++) {
      for (final sql in _migrations[v]) {
        await db.execute(sql);
      }
    }
  }

  /// Ordered schema migrations. Index 0 creates v1, index 1 creates v2, etc.
  static const _migrations = <List<String>>[
    _v1Schema,
  ];

  static const _v1Schema = [
    '''
    CREATE TABLE users (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      email TEXT NOT NULL UNIQUE,
      bio TEXT NOT NULL DEFAULT '',
      password_hash TEXT NOT NULL,
      salt TEXT NOT NULL,
      created_at INTEGER NOT NULL
    )''',
    '''
    CREATE TABLE session (
      id INTEGER PRIMARY KEY CHECK (id = 1),
      user_id TEXT NOT NULL
    )''',
    '''
    CREATE TABLE events (
      id TEXT PRIMARY KEY,
      organizer_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      title TEXT NOT NULL,
      description TEXT NOT NULL,
      category TEXT NOT NULL,
      starts_at INTEGER NOT NULL,
      location TEXT NOT NULL,
      privacy TEXT NOT NULL,
      capacity INTEGER NOT NULL,
      created_at INTEGER NOT NULL
    )''',
    '''
    CREATE TABLE rsvps (
      event_id TEXT NOT NULL REFERENCES events(id) ON DELETE CASCADE,
      user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      created_at INTEGER NOT NULL,
      PRIMARY KEY (event_id, user_id)
    )''',
    '''
    CREATE TABLE messages (
      id TEXT PRIMARY KEY,
      event_id TEXT NOT NULL REFERENCES events(id) ON DELETE CASCADE,
      sender_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      text TEXT NOT NULL,
      sent_at INTEGER NOT NULL
    )''',
    '''
    CREATE TABLE notifications (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      kind TEXT NOT NULL,
      title TEXT NOT NULL,
      body TEXT NOT NULL,
      event_id TEXT,
      created_at INTEGER NOT NULL,
      read INTEGER NOT NULL DEFAULT 0
    )''',
    'CREATE INDEX idx_rsvps_user ON rsvps(user_id)',
    'CREATE INDEX idx_messages_event ON messages(event_id, sent_at)',
    'CREATE INDEX idx_notifications_user ON notifications(user_id, created_at)',
  ];

  static Future<void> _seed(Database db) async {
    final now = DateTime.now();
    final created = now.millisecondsSinceEpoch;
    const demoPassword = 'password123';

    Future<void> user(String id, String name, String email, String bio) async {
      final salt = PasswordHasher.newSalt();
      await db.insert('users', {
        'id': id,
        'name': name,
        'email': email,
        'bio': bio,
        'password_hash': PasswordHasher.hash(demoPassword, salt),
        'salt': salt,
        'created_at': created,
      });
    }

    await user('u-ava', 'Ava Thompson', 'ava@circle.app', 'Mystery novels, mulled wine, good company.');
    await user('u-ravi', 'Ravi Kumar', 'ravi@circle.app', 'Weekend climber and tinkerer.');
    await user('u-mia', 'Mia Chen', 'mia@circle.app', 'Painter. Always carrying a sketchbook.');
    await user('u-demo', 'Demo User', 'demo@circle.app', 'Exploring circles near me.');

    DateTime at(int days, int hour, [int minute = 0]) =>
        DateTime(now.year, now.month, now.day + days, hour, minute);

    final events = <Map<String, Object?>>[
      _eventRow('e1', 'u-ava', 'Sunday Mystery Book Club',
          'Five of us, one whodunit a month. This month: The Thursday Murder Club. Bring your favourite clue and a strong opinion about the butler.',
          'bookClub', at(2, 18), 'Cafe Lumière, 12 Park Street', 'public', 12),
      _eventRow('e2', 'u-mia', 'Watercolour for Beginners',
          'No talent required. We cover wet-on-wet, washes and how to stop fearing the white page. Supplies provided for the first session.',
          'art', at(4, 10), 'Community Arts Hall, Room 3', 'public', 10),
      _eventRow('e3', 'u-ravi', 'Rust & Riddles: Intro Workshop',
          'A friendly hands-on intro to Rust. We write our first crate, break the borrow checker on purpose and fix it together.',
          'tech', at(6, 14, 30), 'Innovation Hub, Level 2', 'public', 25),
      _eventRow('e4', 'u-ravi', 'Sunrise Trail Walk',
          'Easy 8 km loop with a view at the top. Bring water, a warm layer and breakfast to share.',
          'outdoor', at(9, 6), 'Hilltop Trailhead', 'public', 9),
      _eventRow('e5', 'u-ava', 'Exam Prep Study Circle',
          'Invite-only study sprint. Pomodoros, past papers and honest feedback. Quiet room, phones in the bag.',
          'study', at(3, 19), 'Library Study Room B', 'private', 6),
      _eventRow('e6', 'u-mia', 'Acoustic Jam Night',
          'Bring an instrument or just your voice. Open mic, a house band that is only slightly rehearsed, and a lot of joy.',
          'music', at(11, 20), 'The Basement Bar', 'public', 30),
      _eventRow('e7', 'u-ravi', 'Five-a-side Football',
          'Casual kick-about. Mixed skill welcome, rotating teams, shin pads strongly recommended.',
          'sports', at(1, 19, 30), 'Riverside Pitch 4', 'public', 14),
    ];
    for (final e in events) {
      await db.insert('events', e);
    }

    for (final r in <(String, String)>[
      ('e1', 'u-ravi'), ('e1', 'u-demo'),
      ('e3', 'u-ava'),
      ('e4', 'u-mia'), ('e4', 'u-ava'),
      ('e7', 'u-demo'),
    ]) {
      await db.insert('rsvps', {'event_id': r.$1, 'user_id': r.$2, 'created_at': created});
    }

    final msgs = [
      ('m1', 'e1', 'u-ava', 'Hi everyone! Bring your favourite clue to the table.', now.subtract(const Duration(hours: 5))),
      ('m2', 'e1', 'u-ravi', 'Count me in. I have a theory about the butler already.', now.subtract(const Duration(hours: 4))),
    ];
    for (final m in msgs) {
      await db.insert('messages', {
        'id': m.$1,
        'event_id': m.$2,
        'sender_id': m.$3,
        'text': m.$4,
        'sent_at': m.$5.millisecondsSinceEpoch,
      });
    }

    await _notification(db, 'n1', 'u-demo', 'welcome', 'Welcome to CircleOfInterest',
        'Browse events near your interests or host your own circle.', null,
        now.subtract(const Duration(days: 1)), read: true);
    await _notification(db, 'n2', 'u-demo', 'rsvp', 'Ava Thompson invited you',
        'Sunday Mystery Book Club is on Sunday at 6:00 PM. Bring a clue.', 'e1',
        now.subtract(const Duration(hours: 2)));
    await _notification(db, 'n3', 'u-demo', 'info', 'Spots are filling up',
        'Sunrise Trail Walk has only a couple of spots left.', 'e4',
        now.subtract(const Duration(hours: 9)));
  }

  static Map<String, Object?> _eventRow(
    String id,
    String organizerId,
    String title,
    String description,
    String category,
    DateTime startsAt,
    String location,
    String privacy,
    int capacity,
  ) =>
      {
        'id': id,
        'organizer_id': organizerId,
        'title': title,
        'description': description,
        'category': category,
        'starts_at': startsAt.millisecondsSinceEpoch,
        'location': location,
        'privacy': privacy,
        'capacity': capacity,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      };

  static Future<void> _notification(
    Database db,
    String id,
    String userId,
    String kind,
    String title,
    String body,
    String? eventId,
    DateTime at, {
    bool read = false,
  }) =>
      db.insert('notifications', {
        'id': id,
        'user_id': userId,
        'kind': kind,
        'title': title,
        'body': body,
        'event_id': eventId,
        'created_at': at.millisecondsSinceEpoch,
        'read': read ? 1 : 0,
      });
}
