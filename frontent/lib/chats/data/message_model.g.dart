// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'message_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChatMessage _$ChatMessageFromJson(Map<String, dynamic> json) => ChatMessage(
      id: (json['id'] as num).toInt(),
      authorId: (json['author_id'] as num).toInt(),
      eventId: (json['event_id'] as num).toInt(),
      sentAt: DateTimeExtension.parseUtc(json['sent_at'] as String),
      savedAt: DateTimeExtension.parseUtc(json['saved_at'] as String),
      messageType: $enumDecode(_$MessageTypeEnumMap, json['message_type']),
      text: json['text'] as String?,
      mediaId: (json['media_id'] as num?)?.toInt(),
      repliedMessageId: (json['replied_message_id'] as num?)?.toInt(),
      modified: json['modified'] as bool? ?? false,
      reactions: json['reactions'] == null
          ? const {}
          : ChatMessage._emojiReactionsFromJson(json['reactions'] as List),
    );

Map<String, dynamic> _$ChatMessageToJson(ChatMessage instance) {
  final val = <String, dynamic>{
    'id': instance.id,
    'author_id': instance.authorId,
    'event_id': instance.eventId,
    'sent_at': instance.sentAt.toIso8601String(),
    'saved_at': instance.savedAt.toIso8601String(),
    'message_type': _$MessageTypeEnumMap[instance.messageType]!,
  };

  void writeNotNull(String key, dynamic value) {
    if (value != null) {
      val[key] = value;
    }
  }

  writeNotNull('text', instance.text);
  writeNotNull('media_id', instance.mediaId);
  writeNotNull('replied_message_id', instance.repliedMessageId);
  val['modified'] = instance.modified;
  val['reactions'] = ChatMessage._emojiReactionsToJson(instance.reactions);
  return val;
}

const _$MessageTypeEnumMap = {
  MessageType.unknown: 'unknown',
  MessageType.audio: 'audio',
  MessageType.video: 'video',
  MessageType.deleted: 'deleted',
  MessageType.image: 'image',
  MessageType.text: 'text',
};
