import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/chat_message.dart';
import '../models/circle_event.dart';

/// Single data boundary for the app. Blocs and screens depend only on this.
/// Implemented by [SupabaseAppRepository]; tests use fakes.
abstract interface class AppRepository {
  Future<AppUser?> currentUser();
  Future<AppUser> signIn({required String email, required String password});
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
  });
  Future<void> signOut();
  Future<AppUser> updateProfile({
    required String userId,
    required String name,
    required String bio,
  });

  /// Events the current user is allowed to see (RLS applies server-side).
  Future<List<CircleEvent>> fetchEvents();

  /// Creates the event. The organizer is always the signed-in user.
  Future<CircleEvent> createEvent(CircleEvent event);

  /// Joins (`join: true`) or leaves an event and returns the updated event.
  Future<CircleEvent> setRsvp({
    required String eventId,
    required String userId,
    required bool join,
  });

  /// Host only. Saves the new details; attendees are notified by the database.
  Future<CircleEvent> updateEvent(CircleEvent event);

  /// Joins a private event with its invite code. Returns the event.
  Future<CircleEvent> joinByInviteCode(String code);

  /// Host only: the invite code for a private event, or null.
  Future<String?> inviteCode(String eventId);

  /// Public profile of any user (name, bio). Null if not found.
  Future<AppUser?> profile(String userId);

  /// Host only. Removes the event and notifies attendees.
  Future<void> cancelEvent({required String eventId, required String userId});

  /// Current chat history for an event, oldest first.
  Future<List<ChatMessage>> messages(String eventId);

  /// Live chat: emits the full history whenever a message is added.
  Stream<List<ChatMessage>> watchMessages(String eventId);

  Future<ChatMessage> sendMessage(ChatMessage message);

  Future<List<AppNotification>> notifications(String userId);
  Future<void> markAllNotificationsRead(String userId);
}

/// Error with a message that is safe to show to the user.
class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}
