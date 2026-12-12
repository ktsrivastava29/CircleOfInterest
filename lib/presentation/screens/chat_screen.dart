import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/responsive/breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/initials_avatar.dart';
import '../../data/models/app_user.dart';
import '../../data/models/chat_message.dart';
import '../../data/models/circle_event.dart';
import '../../data/repositories/app_repository.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../logic/chat/chat_cubit.dart';
import '../../logic/events/events_bloc.dart';

class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthBloc b) => b.state.user);
    final event = context.select((EventsBloc b) => b.state.eventById(eventId));

    if (user == null || event == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(icon: Icons.forum_outlined, title: 'Chat unavailable'),
      );
    }
    final canChat = event.isHosted(user.id) || event.isJoined(user.id);
    if (!canChat) {
      return Scaffold(
        appBar: AppBar(title: const Text('Group chat')),
        body: const EmptyState(
          icon: Icons.lock_outline_rounded,
          title: 'Join to chat',
          message: 'Only hosts and attendees can see this conversation.',
        ),
      );
    }

    return BlocProvider(
      create: (ctx) => ChatCubit(
        repository: ctx.read<AppRepository>(),
        eventId: eventId,
        user: user,
      ),
      child: _ChatView(event: event, user: user),
    );
  }
}

class _ChatView extends StatefulWidget {
  const _ChatView({required this.event, required this.user});

  final CircleEvent event;
  final AppUser user;

  @override
  State<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<_ChatView> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text;
    if (text.trim().isEmpty) return;
    _input.clear();
    context.read<ChatCubit>().send(text);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent + 80,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.wide;
    final memberCount = widget.event.attendees.length + 1;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.event.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium),
            Text('$memberCount members', style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant)),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: wide ? 760 : double.infinity),
          child: Column(
            children: [
              Expanded(
                child: BlocBuilder<ChatCubit, ChatState>(
                  builder: (context, state) {
                    if (state.loading) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (state.messages.isEmpty) {
                      return const EmptyState(
                        icon: Icons.chat_bubble_outline_rounded,
                        title: 'No messages yet',
                        message: 'Say hi and coordinate the details with the group.',
                      );
                    }
                    return ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      itemCount: state.messages.length,
                      itemBuilder: (context, i) {
                        final m = state.messages[i];
                        final prev = i > 0 ? state.messages[i - 1] : null;
                        final sameSender = prev != null && prev.senderId == m.senderId;
                        return _Bubble(
                          message: m,
                          mine: m.senderId == widget.user.id,
                          showName: !sameSender,
                        );
                      },
                    );
                  },
                ),
              ),
              _Composer(controller: _input, onSend: _send),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.mine, required this.showName});

  final ChatMessage message;
  final bool mine;
  final bool showName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bubbleColor = mine ? scheme.primary : scheme.surface;
    final textColor = mine ? Colors.white : scheme.onSurface;

    final bubble = Container(
      constraints: const BoxConstraints(maxWidth: 480),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bubbleColor,
        border: mine ? null : Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(mine ? 18 : 4),
          bottomRight: Radius.circular(mine ? 4 : 18),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(message.text, style: TextStyle(color: textColor, fontSize: 15, height: 1.4)),
          ),
          const SizedBox(height: 3),
          Text(
            formatTime(message.sentAt),
            style: TextStyle(color: textColor.withValues(alpha: 0.7), fontSize: 11),
          ),
        ],
      ),
    );

    return Padding(
      padding: EdgeInsets.only(top: showName ? 12 : 3),
      child: Row(
        mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!mine)
            SizedBox(
              width: 34,
              child: showName ? InitialsAvatar(name: message.senderName, radius: 15) : null,
            ),
          if (!mine) const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                if (showName && !mine)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 4),
                    child: Text(message.senderName,
                        style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700)),
                  ),
                bubble,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({required this.controller, required this.onSend});

  final TextEditingController controller;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border(top: BorderSide(color: theme.dividerColor)),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                decoration: const InputDecoration(
                  hintText: 'Message the group',
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 10),
            IconButton.filled(
              tooltip: 'Send',
              style: IconButton.styleFrom(backgroundColor: AppColors.brand),
              onPressed: onSend,
              icon: const Icon(Icons.send_rounded, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
