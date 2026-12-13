import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/app_user.dart';
import '../../data/models/chat_message.dart';
import '../../data/repositories/app_repository.dart';

class ChatState extends Equatable {
  const ChatState({this.messages = const [], this.loading = true, this.error});

  final List<ChatMessage> messages;
  final bool loading;
  final String? error;

  @override
  List<Object?> get props => [messages, loading, error];
}

/// Live group chat for one event. History comes from [AppRepository.watchMessages],
/// so messages from other members appear without a reload.
class ChatCubit extends Cubit<ChatState> {
  ChatCubit({
    required AppRepository repository,
    required this.eventId,
    required this.user,
  })  : _repo = repository,
        super(const ChatState()) {
    _subscription = _repo.watchMessages(eventId).listen(
      (messages) {
        if (isClosed) return;
        emit(ChatState(messages: messages, loading: false));
      },
      onError: (Object e) {
        if (isClosed) return;
        emit(ChatState(messages: state.messages, loading: false, error: _describe(e)));
      },
    );
  }

  final AppRepository _repo;
  final String eventId;
  final AppUser user;
  StreamSubscription<List<ChatMessage>>? _subscription;

  Future<void> send(String text) async {
    final body = text.trim();
    if (body.isEmpty) return;
    try {
      await _repo.sendMessage(ChatMessage(
        id: '',
        eventId: eventId,
        senderId: user.id,
        senderName: user.name,
        text: body,
        sentAt: DateTime.now(),
      ));
      // Don't rely on realtime for our own message: reload history now.
      final messages = await _repo.messages(eventId);
      if (isClosed) return;
      emit(ChatState(messages: messages, loading: false));
    } on Object catch (e) {
      if (isClosed) return;
      emit(ChatState(messages: state.messages, loading: false, error: _describe(e)));
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }

  static String _describe(Object e) => e.toString();
}
