import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/chat_message.dart';
import '../models/circle_event.dart';
import '../models/event_category.dart';
import 'app_repository.dart';

/// Local, in-memory implementation with seeded demo data. Lets the whole app
/// run without a backend. Demo login: demo@circle.app / password123
class InMemoryAppRepository implements AppRepository {
  InMemoryAppRepository({this.latency = const Duration(milliseconds: 300)}) {
    _seed();
  }

  final Duration latency;
  final Map<String, _Account> _accounts = {};
  final List<CircleEvent> _events = [];
  final Map<String, List<ChatMessage>> _messages = {};
  final List<AppNotification> _notifications = [];
  AppUser? _current;
  int _seq = 0;

  String _newId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}-${_seq++}';

  Future<T> _later<T>(T Function() action) async {
    await Future<void>.delayed(latency);
    return action();
  }

  @override
  Future<AppUser?> currentUser() => _later(() => _current);

  @override
  Future<AppUser> signIn({required String email, required String password}) =>
      _later(() {
        final acc = _accounts[email.trim().toLowerCase()];
        if (acc == null || acc.password != password) {
          throw const AppException('Wrong email or password.');
        }
        _current = acc.user;
        return acc.user;
      });

  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
  }) =>
      _later(() {
        final key = email.trim().toLowerCase();
        if (_accounts.containsKey(key)) {
          throw const AppException('An account with this email already exists.');
        }
        final user = AppUser(
          id: _newId('u'),
          name: name.trim(),
          email: key,
        );
        _accounts[key] = _Account(user, password);
        _current = user;
        return user;
      });

  @override
  Future<void> signOut() => _later(() => _current = null);

  @override
  Future<AppUser> updateProfile(AppUser user) => _later(() {
        final key = user.email;
        final acc = _accounts[key];
        if (acc == null) throw const AppException('Account not found.');
        _accounts[key] = _Account(user, acc.password);
        _current = user;
        for (var i = 0; i < _events.length; i++) {
          final e = _events[i];
          final attendees = Map<String, String>.of(e.attendees);
          if (attendees.containsKey(user.id)) attendees[user.id] = user.name;
          _events[i] = e.copyWith(
            organizerName: e.organizerId == user.id ? user.name : null,
            attendees: attendees,
          );
        }
        return user;
      });

  @override
  Future<List<CircleEvent>> fetchEvents() =>
      _later(() => List.unmodifiable(_events));

  @override
  Future<CircleEvent> createEvent(CircleEvent event) => _later(() {
        final created = event.copyWith(id: _newId('e'));
        _events.add(created);
        return created;
      });

  @override
  Future<CircleEvent> setRsvp({
    required String eventId,
    required String userId,
    required String userName,
    required bool join,
  }) =>
      _later(() {
        final i = _events.indexWhere((e) => e.id == eventId);
        if (i < 0) throw const AppException('Event not found.');
        final ev = _events[i];
        final attendees = Map<String, String>.of(ev.attendees);
        if (join) {
          if (!attendees.containsKey(userId) && ev.isFull) {
            throw const AppException('This event is full.');
          }
          attendees[userId] = userName;
        } else {
          attendees.remove(userId);
        }
        final updated = ev.copyWith(attendees: attendees);
        _events[i] = updated;
        return updated;
      });

  @override
  Future<List<ChatMessage>> messages(String eventId) =>
      _later(() => List.unmodifiable(_messages[eventId] ?? const []));

  @override
  Future<ChatMessage> sendMessage(ChatMessage message) => _later(() {
        final saved = message.copyWith(id: _newId('m'));
        _messages.putIfAbsent(message.eventId, () => []).add(saved);
        return saved;
      });

  @override
  Future<List<AppNotification>> notifications() =>
      _later(() => List.unmodifiable(_notifications));

  // ---------------------------------------------------------------- seed data

  void _seed() {
    final now = DateTime.now();
    DateTime at(int days, int hour, [int minute = 0]) =>
        DateTime(now.year, now.month, now.day + days, hour, minute);

    final ava = AppUser(
      id: 'u-ava',
      name: 'Ava Thompson',
      email: 'ava@circle.app',
      bio: 'Mystery novels, mulled wine, good company.',
    );
    final ravi = AppUser(
      id: 'u-ravi',
      name: 'Ravi Kumar',
      email: 'ravi@circle.app',
      bio: 'Weekend climber and tinkerer.',
    );
    final mia = AppUser(
      id: 'u-mia',
      name: 'Mia Chen',
      email: 'mia@circle.app',
      bio: 'Painter. Always carrying a sketchbook.',
    );
    final demo = AppUser(
      id: 'u-demo',
      name: 'Demo User',
      email: 'demo@circle.app',
      bio: 'Exploring circles near me.',
    );
    for (final u in [ava, ravi, mia, demo]) {
      _accounts[u.email] = _Account(u, 'password123');
    }

    _events.addAll([
      CircleEvent(
        id: 'e1',
        title: 'Sunday Mystery Book Club',
        description:
            'Five of us, one whodunit a month. This month: The Thursday Murder '
            'Club. Bring your favourite clue and a strong opinion about the '
            'butler. Coffee is on the table, cake is on the house.',
        category: EventCategory.bookClub,
        startsAt: at(2, 18),
        location: 'Cafe Lumière, 12 Park Street',
        organizerId: ava.id,
        organizerName: ava.name,
        privacy: EventPrivacy.public,
        capacity: 12,
        attendees: {ravi.id: ravi.name, demo.id: demo.name},
      ),
      CircleEvent(
        id: 'e2',
        title: 'Watercolour for Beginners',
        description:
            'No talent required. We will cover wet-on-wet, washes and how to '
            'stop fearing the white page. All supplies provided for the first '
            'session.',
        category: EventCategory.art,
        startsAt: at(4, 10),
        location: 'Community Arts Hall, Room 3',
        organizerId: mia.id,
        organizerName: mia.name,
        privacy: EventPrivacy.public,
        capacity: 10,
      ),
      CircleEvent(
        id: 'e3',
        title: 'Rust & Riddles: Intro Workshop',
        description:
            'A friendly hands-on intro to Rust. We will write our first crate, '
            'break the borrow checker on purpose and fix it together.',
        category: EventCategory.tech,
        startsAt: at(6, 14, 30),
        location: 'Innovation Hub, Level 2',
        organizerId: ravi.id,
        organizerName: ravi.name,
        privacy: EventPrivacy.public,
        capacity: 25,
        attendees: {ava.id: ava.name},
      ),
      CircleEvent(
        id: 'e4',
        title: 'Sunrise Trail Walk',
        description:
            'Easy 8 km loop with a view at the top. Bring water, a warm layer '
            'and breakfast to share.',
        category: EventCategory.outdoor,
        startsAt: at(9, 6, 0),
        location: 'Hilltop Trailhead',
        organizerId: ravi.id,
        organizerName: ravi.name,
        privacy: EventPrivacy.public,
        capacity: 9,
        attendees: {
          mia.id: mia.name,
          ava.id: ava.name,
          'u-x1': 'Sam Lee',
          'u-x2': 'Priya Nair',
          'u-x3': 'Tom Briggs',
          'u-x4': 'Zoe Park',
          'u-x5': 'Leo Silva',
          'u-x6': 'Nina Ortiz',
        },
      ),
      CircleEvent(
        id: 'e5',
        title: 'Exam Prep Study Circle',
        description:
            'Invite-only study sprint. Pomodoros, past papers and honest '
            'feedback. Quiet room, phones in the bag.',
        category: EventCategory.study,
        startsAt: at(3, 19),
        location: 'Library Study Room B',
        organizerId: ava.id,
        organizerName: ava.name,
        privacy: EventPrivacy.private,
        capacity: 6,
      ),
      CircleEvent(
        id: 'e6',
        title: 'Acoustic Jam Night',
        description:
            'Bring an instrument or just bring your voice. Open mic, a '
            'house band that is only slightly rehearsed, and a lot of joy.',
        category: EventCategory.music,
        startsAt: at(11, 20),
        location: 'The Basement Bar',
        organizerId: mia.id,
        organizerName: mia.name,
        privacy: EventPrivacy.public,
        capacity: 30,
      ),
      CircleEvent(
        id: 'e7',
        title: 'Five-a-side Football',
        description:
            'Casual kick-about. Mixed skill welcome, rotating teams, shin pads '
            'strongly recommended.',
        category: EventCategory.sports,
        startsAt: at(1, 19, 30),
        location: 'Riverside Pitch 4',
        organizerId: ravi.id,
        organizerName: ravi.name,
        privacy: EventPrivacy.public,
        capacity: 14,
        attendees: {demo.id: demo.name},
      ),
    ]);

    _messages['e1'] = [
      ChatMessage(
        id: 'm1',
        eventId: 'e1',
        senderId: ava.id,
        senderName: ava.name,
        text: 'Hi everyone! Bring your favourite clue to the table.',
        sentAt: now.subtract(const Duration(hours: 5)),
      ),
      ChatMessage(
        id: 'm2',
        eventId: 'e1',
        senderId: ravi.id,
        senderName: ravi.name,
        text: 'Count me in. I have a theory about the butler already.',
        sentAt: now.subtract(const Duration(hours: 4)),
      ),
    ];

    _notifications.addAll([
      AppNotification(
        id: 'n1',
        title: 'Ava invited you to Sunday Mystery Book Club',
        body: 'Thursday night reminder: read chapters 1–4 before Sunday.',
        createdAt: now.subtract(const Duration(hours: 2)),
        eventId: 'e1',
      ),
      AppNotification(
        id: 'n2',
        title: 'Spots are filling up',
        body: 'Sunrise Trail Walk has only 1 spot left.',
        createdAt: now.subtract(const Duration(hours: 9)),
        eventId: 'e4',
      ),
      AppNotification(
        id: 'n3',
        title: 'Welcome to CircleOfInterest',
        body: 'Browse events near your interests or host your own circle.',
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    ]);
  }
}

class _Account {
  _Account(this.user, this.password);

  final AppUser user;
  final String password;
}
