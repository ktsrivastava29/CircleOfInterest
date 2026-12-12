import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/chat_message.dart';
import '../models/circle_event.dart';

/// Single data boundary for the app. Screens and blocs depend only on this
/// interface; swap the implementation (e.g. a Supabase-backed one) without
/// touching UI code.
abstract interface class AppRepository {
  Future<AppUser?> currentUser();
  Future<AppUser> signIn({required String email, required String password});
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
  });
  Future<void> signOut();
  Future<AppUser> updateProfile(AppUser user);

  Future<List<CircleEvent>> fetchEvents();
  Future<CircleEvent> createEvent(CircleEvent event);
  Future<CircleEvent> setRsvp({
    required String eventId,
    required String userId,
    required String userName,
    required bool join,
  });

  Future<List<ChatMessage>> messages(String eventId);
  Future<ChatMessage> sendMessage(ChatMessage message);

  Future<List<AppNotification>> notifications();
}

/// Error with a message safe to show to the user.
class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}
