import 'package:equatable/equatable.dart';

class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    this.eventId,
  });

  final String id;
  final String title;
  final String body;
  final DateTime createdAt;

  /// When set, tapping the notification opens this event.
  final String? eventId;

  @override
  List<Object?> get props => [id, title, body, createdAt, eventId];
}
