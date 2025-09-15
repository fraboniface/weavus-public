import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:json_annotation/json_annotation.dart';

import 'package:app/extensions.dart';
import 'package:app/media/media.dart';

part 'message_model.g.dart';

enum MessageType {
  @JsonValue('unknown')
  unknown,
  @JsonValue('audio')
  audio,
  @JsonValue('video')
  video,
  @JsonValue('deleted')
  deleted,
  @JsonValue('image')
  image,
  @JsonValue('text')
  text,
}

@JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: false)
class ChatMessage extends Equatable {
  const ChatMessage({
    required this.id,
    required this.authorId,
    required this.eventId,
    required this.sentAt,
    required this.savedAt,
    required this.messageType,
    this.text,
    this.mediaId,
    this.repliedMessageId,
    this.modified = false,
    this.reactions = const {},
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) =>
      _$ChatMessageFromJson(json);
  Map<String, dynamic> toJson() => _$ChatMessageToJson(this);

  /// Returns an empty version of the message with null text and mediaId.
  /// Used when the user deletes a message.
  ChatMessage deleteAndReplaceWith([String? newText]) => ChatMessage(
      id: id,
      authorId: authorId,
      eventId: eventId,
      sentAt: sentAt,
      savedAt: savedAt,
      modified: modified,
      messageType: MessageType.deleted,
      text: newText);

  ChatMessage swapText(String newText) => ChatMessage(
      id: id,
      authorId: authorId,
      eventId: eventId,
      sentAt: sentAt,
      savedAt: savedAt,
      messageType: messageType,
      modified: true,
      text: newText,
      mediaId: mediaId,
      repliedMessageId: repliedMessageId,
      reactions: reactions);

  ChatMessage copyWithReaction(int userId, String? emoji) {
    Map<int, String> newReactions = Map.of(reactions);
    if (emoji == null) {
      newReactions.remove(userId);
    } else {
      newReactions[userId] = emoji;
    }
    return ChatMessage(
        id: id,
        authorId: authorId,
        eventId: eventId,
        sentAt: sentAt,
        savedAt: savedAt,
        messageType: messageType,
        modified: modified,
        text: text,
        mediaId: mediaId,
        repliedMessageId: repliedMessageId,
        reactions: newReactions);
  }

  final int id;

  /// id of the user that wrote the message
  final int authorId;
  final int eventId;

  /// Timestamp at which the message has been sent,
  /// that is from the author's point of view
  @JsonKey(fromJson: DateTimeExtension.parseUtc)
  final DateTime sentAt;

  /// Timestamp at which the message was saved in the backend DB.
  @JsonKey(fromJson: DateTimeExtension.parseUtc)
  final DateTime savedAt;

  /// Type of the message (text)
  final MessageType messageType;

  /// Text of the message, if it's a text message
  final String? text;

  /// Id of the media file associated to the message
  /// Non-null if it's an image or video message.
  final int? mediaId;

  final int? repliedMessageId;

  /// Whether the author has edited the message after sending it
  final bool modified;

  @JsonKey(fromJson: _emojiReactionsFromJson, toJson: _emojiReactionsToJson)
  final Map<int, String> reactions;

  @override
  List<Object?> get props => [
        id,
        authorId,
        eventId,
        sentAt,
        savedAt,
        text,
        mediaId,
        repliedMessageId,
        modified,
        reactions
      ];

  /// Outputs the string representation of the message in the list of chats.
  ///
  /// TextMessage: "Firtname: [text]" (full text for now, should truncate)
  /// ImageMessage: "Firstname posted an image"
  ///
  /// Used only if the message is the most recent message of the chat.
  String toNiceString(String? authorName, BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    authorName ??= localization.unknown;
    if (text?.isNotEmpty == true) {
      return "$authorName : $text";
    } else if (mediaId != null) {
      return localization.postedAnImageMessage(authorName);
    } else {
      return localization.deletedAMessage(authorName);
    }
  }

  Duration timeDiff(ChatMessage other) {
    return savedAt.difference(other.savedAt);
  }

  bool sameAuthor(ChatMessage msg) {
    return authorId == msg.authorId;
  }

  static Map<int, String> _emojiReactionsFromJson(List<dynamic> data) =>
      <int, String>{for (var r in data) r['user_id']: r['emoji']};

  static List<dynamic> _emojiReactionsToJson(Map<int, String> reactions) => [
        for (var e in reactions.entries) {'user_id': e.key, 'emoji': e.value}
      ];
}

class ChatMessageWithMedia extends ChatMessage {
  const ChatMessageWithMedia(
      {required super.id,
      required super.authorId,
      required super.eventId,
      required super.sentAt,
      required super.savedAt,
      required super.messageType,
      required super.modified,
      super.text,
      super.mediaId,
      super.repliedMessageId,
      this.media});

  factory ChatMessageWithMedia.from(
          {required ChatMessage message, Media? media}) =>
      ChatMessageWithMedia(
          id: message.id,
          authorId: message.authorId,
          eventId: message.eventId,
          sentAt: message.sentAt,
          savedAt: message.savedAt,
          messageType: message.messageType,
          modified: message.modified,
          text: message.text,
          mediaId: message.mediaId,
          repliedMessageId: message.repliedMessageId,
          media: media);

  final Media? media;
}
