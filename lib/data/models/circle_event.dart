import 'package:equatable/equatable.dart';

import 'event_category.dart';

enum EventPrivacy { public, private }

class CircleEvent extends Equatable {
  const CircleEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.startsAt,
    required this.location,
    required this.organizerId,
    required this.organizerName,
    required this.privacy,
    required this.capacity,
    this.attendees = const {},
  });

  final String id;
  final String title;
  final String description;
  final EventCategory category;
  final DateTime startsAt;
  final String location;
  final String organizerId;
  final String organizerName;
  final EventPrivacy privacy;
  final int capacity;

  /// userId -> display name of everyone who RSVP'd (organizer not included).
  final Map<String, String> attendees;

  bool isHosted(String userId) => organizerId == userId;
  bool isJoined(String userId) => attendees.containsKey(userId);
  bool get isFull => attendees.length >= capacity;
  int get spotsLeft => (capacity - attendees.length).clamp(0, capacity);

  /// Private events are only visible to their host and attendees.
  bool canSee(String userId) =>
      privacy == EventPrivacy.public || isHosted(userId) || isJoined(userId);

  CircleEvent copyWith({
    String? id,
    String? organizerName,
    Map<String, String>? attendees,
  }) =>
      CircleEvent(
        id: id ?? this.id,
        title: title,
        description: description,
        category: category,
        startsAt: startsAt,
        location: location,
        organizerId: organizerId,
        organizerName: organizerName ?? this.organizerName,
        privacy: privacy,
        capacity: capacity,
        attendees: attendees ?? this.attendees,
      );

  @override
  List<Object?> get props => [
        id,
        title,
        description,
        category,
        startsAt,
        location,
        organizerId,
        organizerName,
        privacy,
        capacity,
        attendees,
      ];
}
