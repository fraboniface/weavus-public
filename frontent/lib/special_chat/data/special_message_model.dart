import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

import 'package:app/chats/chats.dart';
import 'package:app/extensions.dart';

part 'special_message_model.g.dart';

enum SpecialMessageType {
  @JsonValue('intro')
  intro,

  @JsonValue('announcement')
  announcement,

  @JsonValue('feedback')
  feedback
}

@JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: false)
class SpecialMessage extends Equatable {
  const SpecialMessage(
      {required this.text,
      required this.sentAt,
      required this.category,
      this.fromUser = false});
  final String text;
  final bool fromUser;
  final SpecialMessageType category;

  @JsonKey(fromJson: DateTimeExtension.parseUtc)
  final DateTime sentAt;

  factory SpecialMessage.fromJson(Map<String, dynamic> json) =>
      _$SpecialMessageFromJson(json);
  Map<String, dynamic> toJson() => _$SpecialMessageToJson(this);

  factory SpecialMessage.intro(Map<String, dynamic> json) => SpecialMessage(
        text: json['text'] as String,
        sentAt: DateTimeExtension.parseUtc(json['sent_at'] as String),
        category: SpecialMessageType.intro,
        fromUser: false,
      );

  @override
  List<Object> get props => [sentAt, text, category, fromUser];

  ChatMessage toChat(int userId) => ChatMessage(
      id: sentAt.microsecondsSinceEpoch,
      authorId: fromUser ? userId : 0,
      eventId: 0,
      sentAt: sentAt,
      savedAt: sentAt,
      text: text,
      modified: false,
      messageType: MessageType.text);
}
