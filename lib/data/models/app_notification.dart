import 'package:equatable/equatable.dart';

enum NotificationKind { welcome, rsvp, cancelled, updated, info }

class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
    this.eventId,
    this.read = false,
  });

  final String id;
  final NotificationKind kind;
  final String title;
  final String body;
  final DateTime createdAt;

  /// When set, tapping the notification opens this event.
  final String? eventId;
  final bool read;

  AppNotification copyWith({bool? read}) => AppNotification(
        id: id,
        kind: kind,
        title: title,
        body: body,
        createdAt: createdAt,
        eventId: eventId,
        read: read ?? this.read,
      );

  @override
  List<Object?> get props => [id, kind, title, body, createdAt, eventId, read];
}
