import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/chat_message.dart';
import '../models/circle_event.dart';

/// Single data boundary for the app. Blocs and screens depend only on this.
/// Implementations: [LocalAppRepository] (SQLite, default) and
/// [SupabaseAppRepository] (enabled with SUPABASE_URL / SUPABASE_ANON_KEY).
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

  Future<List<CircleEvent>> fetchEvents();

  /// Creates the event. `event.organizerId` must be the signed-in user.
  Future<CircleEvent> createEvent(CircleEvent event);

  /// Joins (`join: true`) or leaves an event and returns the updated event.
  Future<CircleEvent> setRsvp({
    required String eventId,
    required String userId,
    required bool join,
  });

  /// Host only. Removes the event and notifies attendees.
  Future<void> cancelEvent({required String eventId, required String userId});

  Future<List<ChatMessage>> messages(String eventId);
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
