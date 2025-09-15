part of 'chats_bloc.dart';

sealed class ChatsEvent extends Equatable {
  const ChatsEvent();

  @override
  List<Object> get props => [];
}

final class ChatsListenToGlobalSync extends ChatsEvent {}

final class ChatsListenToEventSync extends ChatsEvent {}

final class ChatsListenToNotifications extends ChatsEvent {}

final class ChatsListenToReactions extends ChatsEvent {}

final class ChatsSendTextMessage extends ChatsEvent {
  final int eventId;
  final String text;
  const ChatsSendTextMessage(this.eventId, this.text);
}

final class ChatsSendMediaMessage extends ChatsEvent {
  final XFile file;
  final int eventId;
  final String? publicId;
  const ChatsSendMediaMessage(
      {required this.file, required this.eventId, required this.publicId});
}

final class ChatsEditMessage extends ChatsEvent {
  final int eventId;
  final int messageId;
  final String text;
  const ChatsEditMessage(this.eventId, this.messageId, this.text);
}

final class ChatsDeleteMessage extends ChatsEvent {
  final int eventId;
  final int messageId;
  const ChatsDeleteMessage(this.eventId, this.messageId);
}

final class ChatsSendReaction extends ChatsEvent {
  final int messageId;
  final int userId;
  final int eventId;
  final String? emoji;
  const ChatsSendReaction(
      {required this.messageId,
      required this.userId,
      required this.eventId,
      required this.emoji});
}

final class ChatsSetRepliedMessageId extends ChatsEvent {
  final int? messageId;
  const ChatsSetRepliedMessageId(this.messageId);
}

final class ChatsSetEditedMessageId extends ChatsEvent {
  final int? messageId;
  const ChatsSetEditedMessageId(this.messageId);
}
