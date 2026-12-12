import 'package:equatable/equatable.dart';

class ChatMessage extends Equatable {
  const ChatMessage({
    required this.id,
    required this.eventId,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.sentAt,
  });

  final String id;
  final String eventId;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime sentAt;

  ChatMessage copyWith({String? id}) => ChatMessage(
        id: id ?? this.id,
        eventId: eventId,
        senderId: senderId,
        senderName: senderName,
        text: text,
        sentAt: sentAt,
      );

  @override
  List<Object?> get props => [id, eventId, senderId, senderName, text, sentAt];
}
