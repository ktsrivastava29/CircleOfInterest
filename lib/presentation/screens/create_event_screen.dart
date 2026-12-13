import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/responsive/breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/date_badge.dart';
import '../../core/widgets/page_container.dart';
import '../../core/widgets/section_header.dart';
import '../../data/models/circle_event.dart';
import '../../data/models/event_category.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../logic/events/events_bloc.dart';

class CreateEventScreen extends StatefulWidget {
  /// When set, the form edits this event instead of creating one.
  const CreateEventScreen({super.key, this.existing});

  final CircleEvent? existing;

  @override
  State<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends State<CreateEventScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _location = TextEditingController();
  final _capacity = TextEditingController(text: '12');
  EventCategory _category = EventCategory.study;
  EventPrivacy _privacy = EventPrivacy.public;
  DateTime _date = DateTime.now().add(const Duration(days: 2));
  TimeOfDay _time = const TimeOfDay(hour: 18, minute: 30);

  bool get _editing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _title.text = e.title;
      _description.text = e.description;
      _location.text = e.location;
      _capacity.text = '${e.capacity}';
      _category = e.category;
      _privacy = e.privacy;
      _date = DateTime(e.startsAt.year, e.startsAt.month, e.startsAt.day);
      _time = TimeOfDay(hour: e.startsAt.hour, minute: e.startsAt.minute);
    }
    for (final c in [_title, _description, _location, _capacity]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _location.dispose();
    _capacity.dispose();
    super.dispose();
  }

  DateTime get _startsAt => DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);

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
    final user = context.read<AuthBloc>().state.user;
    if (user == null) return;
    final existing = widget.existing;
    if (existing != null) {
      context.read<EventsBloc>().add(EventUpdated(CircleEvent(
            id: existing.id,
            title: _title.text.trim(),
            description: _description.text.trim(),
            category: _category,
            startsAt: _startsAt,
            location: _location.text.trim(),
            organizerId: existing.organizerId,
            organizerName: existing.organizerName,
            privacy: existing.privacy,
            capacity: int.parse(_capacity.text.trim()),
            attendees: existing.attendees,
          )));
      context.pop();
      return;
    }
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
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.wide;

    final form = Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(title: 'Details'),
          TextFormField(
            controller: _title,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Title'),
            validator: (v) => (v == null || v.trim().length < 3) ? 'Give it a title (3+ characters)' : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _description,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(labelText: 'What will happen?', alignLabelWithHint: true),
            validator: (v) => (v == null || v.trim().length < 10) ? 'Add a short description (10+ characters)' : null,
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<EventCategory>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'Topic'),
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
            onChanged: (c) => setState(() => _category = c ?? _category),
          ),
          const SizedBox(height: 28),
          const SectionHeader(title: 'When & where'),
          Row(
            children: [
              Expanded(
                child: _PickerTile(
                  icon: Icons.calendar_today_rounded,
                  label: 'Date',
                  value: formatFullDate(_date),
                  onTap: _pickDate,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PickerTile(
                  icon: Icons.schedule_rounded,
                  label: 'Time',
                  value: _time.format(context),
                  onTap: _pickTime,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _location,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Location',
              prefixIcon: Icon(Icons.place_outlined),
            ),
            validator: (v) => (v == null || v.trim().length < 3) ? 'Where is it happening?' : null,
          ),
          const SizedBox(height: 28),
          const SectionHeader(title: 'Guests'),
          TextFormField(
            controller: _capacity,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Capacity', helperText: 'Maximum number of attendees'),
            validator: (v) {
              final n = int.tryParse(v?.trim() ?? '');
              if (n == null || n < 1 || n > 500) return 'Enter a number from 1 to 500';
              return null;
            },
          ),
          const SizedBox(height: 14),
          SegmentedButton<EventPrivacy>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: EventPrivacy.public, icon: Icon(Icons.public_rounded), label: Text('Public')),
              ButtonSegment(value: EventPrivacy.private, icon: Icon(Icons.lock_outline_rounded), label: Text('Invite only')),
            ],
            selected: {_privacy},
            onSelectionChanged: _editing ? null : (s) => setState(() => _privacy = s.first),
          ),
          const SizedBox(height: 8),
          Text(
            _editing
                ? 'Privacy cannot be changed after publishing.'
                : _privacy == EventPrivacy.public
                    ? 'Anyone can find and join this event.'
                    : 'Only people with the invite code can join. You will get the code after publishing.',
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 32),
          FilledButton.icon(
            onPressed: _submit,
            icon: const Icon(Icons.celebration_rounded),
            label: Text(_editing ? 'Save changes' : 'Publish event'),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Close',
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.pop(),
        ),
        title: Text(_editing ? 'Edit event' : 'Host an event'),
      ),
      body: SafeArea(
        child: PageContainer(
          maxWidth: wide ? 1000 : 640,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            child: wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: form),
                      const SizedBox(width: 32),
                      Expanded(flex: 2, child: _Preview(preview: _preview)),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Preview(preview: _preview),
                      const SizedBox(height: 24),
                      form,
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  _PreviewData get _preview => _PreviewData(
        title: _title.text.trim().isEmpty ? 'Your event title' : _title.text.trim(),
        category: _category,
        startsAt: _startsAt,
        location: _location.text.trim().isEmpty ? 'Location' : _location.text.trim(),
        isPrivate: _privacy == EventPrivacy.private,
      );
}

class _PreviewData {
  const _PreviewData({
    required this.title,
    required this.category,
    required this.startsAt,
    required this.location,
    required this.isPrivate,
  });

  final String title;
  final EventCategory category;
  final DateTime startsAt;
  final String location;
  final bool isPrivate;
}

class _Preview extends StatelessWidget {
  const _Preview({required this.preview});

  final _PreviewData preview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cat = preview.category;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Preview'),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 120,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(gradient: AppGradients.forColor(cat.color)),
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: DateBadge(date: preview.startsAt),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(cat.label.toUpperCase(),
                        style: theme.textTheme.labelSmall?.copyWith(color: cat.color)),
                    const SizedBox(height: 4),
                    Text(preview.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text(formatWhen(preview.startsAt),
                        style: theme.textTheme.bodySmall),
                    const SizedBox(height: 2),
                    Text(preview.location, style: theme.textTheme.bodySmall),
                    if (preview.isPrivate) ...[
                      const SizedBox(height: 8),
                      Text('Invite only', style: theme.textTheme.labelSmall),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({required this.icon, required this.label, required this.value, required this.onTap});

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: scheme.primary),
        ),
        child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}
