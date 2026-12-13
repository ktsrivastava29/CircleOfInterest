import 'package:circle_of_interest/data/models/circle_event.dart';
import 'package:circle_of_interest/data/models/event_category.dart';
import 'package:circle_of_interest/logic/events/events_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

CircleEvent _ev(String id, {required DateTime at, String location = 'Library'}) => CircleEvent(
      id: id,
      title: 'Event $id',
      description: 'd',
      category: EventCategory.study,
      startsAt: at,
      location: location,
      organizerId: 'host',
      organizerName: 'Host',
      privacy: EventPrivacy.public,
      capacity: 10,
    );

void main() {
  final now = DateTime.now();
  final events = [
    _ev('today', at: now.add(const Duration(hours: 5)), location: 'Central Library'),
    _ev('in3days', at: now.add(const Duration(days: 3)), location: 'Park'),
    _ev('in20days', at: now.add(const Duration(days: 20)), location: 'Library Annex'),
  ];

  EventsState base({DateFilter filter = DateFilter.any, String place = ''}) =>
      EventsState(events: events, userId: 'me', dateFilter: filter, locationQuery: place);

  test('no filters shows all upcoming events', () {
    expect(base().visible.map((e) => e.id), ['today', 'in3days', 'in20days']);
  });

  test('today filter keeps only events starting today', () {
    expect(base(filter: DateFilter.today).visible.map((e) => e.id), ['today']);
  });

  test('this week keeps events in the next 7 days', () {
    expect(base(filter: DateFilter.week).visible.map((e) => e.id), ['today', 'in3days']);
  });

  test('this month keeps events in the next month', () {
    expect(base(filter: DateFilter.month).visible.map((e) => e.id), ['today', 'in3days', 'in20days']);
  });

  test('place filter matches case-insensitively as a substring', () {
    expect(base(place: 'LIBRARY').visible.map((e) => e.id), ['today', 'in20days']);
  });

  test('date and place filters combine', () {
    expect(base(filter: DateFilter.week, place: 'library').visible.map((e) => e.id), ['today']);
  });
}
