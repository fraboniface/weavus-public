part of 'chats_bloc.dart';

enum MessageStatus {
  initial,
  sent,
  sendFailed,
  mediaUploadFailed,
  pending,
  invalidFileType
}

class ChatsState extends Equatable {
  const ChatsState(
      {this.chats = const {},
      this.repliedMessageId,
      this.editedMessageId,
      this.status = MessageStatus.initial});

  /// Map: eventId -> list of messages for that event.
  /// Ordered from most recent to oldest.
  final Map<int, List<ChatMessage>> chats;
  final int? repliedMessageId;
  final int? editedMessageId;
  final MessageStatus status;

  /// Returns a list containing the most recent message of each chat,
  /// themselves ordered from most to least recent.
  List<ChatMessage> get lastMessages => chats.values
      .where((messages) => messages.isNotEmpty)
      .map((messages) => messages.first)
      .toList(); // assumes first is the last message in each chat

  @override
  List<Object?> get props => [chats, repliedMessageId, editedMessageId, status];

  ChatsState copyWith(
          {Map<int, List<ChatMessage>>? chats,
          int? eventId,
          Wrapped<int?>? repliedMessageId,
          Wrapped<int?>? editedMessageId,
          MessageStatus? status}) =>
      ChatsState(
        chats: chats ?? this.chats,
        repliedMessageId: repliedMessageId != null
            ? repliedMessageId.value
            : this.repliedMessageId,
        editedMessageId: editedMessageId != null
            ? editedMessageId.value
            : this.editedMessageId,
        status: status ?? this.status,
      );

  ChatsState setRepliedMessageId(int? value) =>
      copyWith(repliedMessageId: Wrapped.value(value));

  ChatsState setEditedMessageId(int? value) =>
      copyWith(editedMessageId: Wrapped.value(value));

  /// If the message is the first for that event, create a new entry in the map.
  /// Otherwise, inserts the message as the first element in the event's
  /// list of messages.
  ChatsState addMessage(ChatMessage message) => copyWith(
      chats: Map<int, List<ChatMessage>>.of(chats)
        ..update(message.eventId,
            (chat) => List<ChatMessage>.of(chat)..insert(0, message),
            ifAbsent: () => [message]));

  ChatsState editMessageContent(int messageId, int eventId, String? newText) {
    final List<ChatMessage>? chat = chats[eventId];
    if (chat == null) return this;
    final oldMessage = chat.where((m) => m.id == messageId).firstOrNull;
    if (oldMessage == null) return this;
    final idx = chat.indexOf(oldMessage);
    late final ChatMessage newMessage;
    if (newText != null) {
      newMessage = oldMessage.swapText(newText);
    } else {
      newMessage = oldMessage.deleteAndReplaceWith();
    }
    final newChat = List.of(chat)..[idx] = newMessage;
    return copyWith(chats: Map.of(chats)..[eventId] = newChat);
  }

  ChatsState setReaction(
      {required int messageId,
      required int eventId,
      required int userId,
      String? emoji}) {
    final List<ChatMessage>? chat = chats[eventId];
    if (chat == null) return this;
    final oldMessage = chat.where((m) => m.id == messageId).firstOrNull;
    if (oldMessage == null) return this;
    final idx = chat.indexOf(oldMessage);
    final newChat = List.of(chat)
      ..[idx] = oldMessage.copyWithReaction(userId, emoji);
    return copyWith(chats: Map.of(chats)..[eventId] = newChat);
  }

  ChatMessage? getMessageFromId(
          {required int eventId, required int messageId}) =>
      chats[eventId]?.where((element) => element.id == messageId).firstOrNull;

  int messagesSince(int eventId, DateTime? dt, int currentUserId) {
    final messages = chats[eventId];
    if (messages == null ||
        messages.isEmpty ||
        messages.first.authorId == currentUserId) {
      return 0;
    } else if (dt == null) {
      return messages.length;
    } else {
      return messages
          .where((m) => m.savedAt.isAfter(dt) && m.authorId != currentUserId)
          .length;
    }
  }
}
