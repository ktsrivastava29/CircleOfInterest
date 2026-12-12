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

class ChatCubit extends Cubit<ChatState> {
  ChatCubit({
    required AppRepository repository,
    required this.eventId,
    required this.user,
  })  : _repo = repository,
        super(const ChatState()) {
    _load();
  }

  final AppRepository _repo;
  final String eventId;
  final AppUser user;

  Future<void> _load() async {
    try {
      final messages = await _repo.messages(eventId);
      if (isClosed) return;
      emit(ChatState(messages: messages, loading: false));
    } on Object catch (e) {
      if (isClosed) return;
      emit(ChatState(loading: false, error: e.toString()));
    }
  }

  Future<void> send(String text) async {
    final body = text.trim();
    if (body.isEmpty) return;
    try {
      final saved = await _repo.sendMessage(ChatMessage(
        id: '',
        eventId: eventId,
        senderId: user.id,
        senderName: user.name,
        text: body,
        sentAt: DateTime.now(),
      ));
      if (isClosed) return;
      emit(ChatState(messages: [...state.messages, saved], loading: false));
    } on Object catch (e) {
      if (isClosed) return;
      emit(ChatState(messages: state.messages, loading: false, error: e.toString()));
    }
  }
}
