import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/responsive/breakpoints.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/circle_event.dart';
import '../../data/models/event_category.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../logic/events/events_bloc.dart';

class CreateEventScreen extends StatefulWidget {
  const CreateEventScreen({super.key});

  @override
  State<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends State<CreateEventScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _location = TextEditingController();
  final _capacity = TextEditingController(text: '10');

  EventCategory _category = EventCategory.bookClub;
  EventPrivacy _privacy = EventPrivacy.public;
  late DateTime _date = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _time = const TimeOfDay(hour: 18, minute: 0);

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _location.dispose();
    _capacity.dispose();
    super.dispose();
  }

  DateTime get _startsAt =>
      DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_startsAt.isBefore(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pick a time in the future.')),
      );
      return;
    }

    final user = context.read<AuthBloc>().state.user;
    if (user == null) return;

    final messenger = ScaffoldMessenger.of(context);
    context.read<EventsBloc>().add(EventCreated(CircleEvent(
          id: '',
          title: _title.text.trim(),
          description: _description.text.trim(),
          category: _category,
          startsAt: _startsAt,
          location: _location.text.trim(),
          organizerId: user.id,
          organizerName: user.name,
          privacy: _privacy,
          capacity: int.parse(_capacity.text.trim()),
        )));
    messenger.showSnackBar(const SnackBar(content: Text('Event published 🎉')));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Host an event')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Breakpoints.maxForm),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _title,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Event title',
                      prefixIcon: Icon(Icons.title_rounded),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().length < 3) ? 'At least 3 characters' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _description,
                    minLines: 4,
                    maxLines: 8,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'What is it about?',
                      alignLabelWithHint: true,
                    ),
                    validator: (v) =>
                        (v == null || v.trim().length < 10) ? 'Tell people a bit more' : null,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<EventCategory>(
                    initialValue: _category,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: [
                      for (final c in EventCategory.values)
                        DropdownMenuItem(
                          value: c,
                          child: Row(children: [
                            Icon(c.icon, size: 18, color: c.color),
                            const SizedBox(width: 10),
                            Text(c.label),
                          ]),
                        ),
                    ],
                    onChanged: (v) => setState(() => _category = v ?? _category),
                  ),
                  const SizedBox(height: 16),
                  Text('When', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickDate,
                          icon: const Icon(Icons.calendar_today_rounded, size: 18),
                          label: Text(formatDay(_date)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickTime,
                          icon: const Icon(Icons.schedule_rounded, size: 18),
                          label: Text(formatTime(_startsAt)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _location,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Location',
                      prefixIcon: Icon(Icons.place_outlined),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Add a place' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _capacity,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Max attendees',
                      prefixIcon: Icon(Icons.group_outlined),
                    ),
                    validator: (v) {
                      final n = int.tryParse(v?.trim() ?? '');
                      if (n == null || n < 1 || n > 500) return 'Enter 1–500';
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  Text('Who can see it?', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  SegmentedButton<EventPrivacy>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: EventPrivacy.public,
                        icon: Icon(Icons.public_rounded),
                        label: Text('Public'),
                      ),
                      ButtonSegment(
                        value: EventPrivacy.private,
                        icon: Icon(Icons.lock_rounded),
                        label: Text('Invite only'),
                      ),
                    ],
                    selected: {_privacy},
                    onSelectionChanged: (s) => setState(() => _privacy = s.first),
                  ),
                  const SizedBox(height: 28),
                  FilledButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Publish event'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
