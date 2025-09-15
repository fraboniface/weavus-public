// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'special_message_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SpecialMessage _$SpecialMessageFromJson(Map<String, dynamic> json) =>
    SpecialMessage(
      text: json['text'] as String,
      sentAt: DateTimeExtension.parseUtc(json['sent_at'] as String),
      category: $enumDecode(_$SpecialMessageTypeEnumMap, json['category']),
      fromUser: json['from_user'] as bool? ?? false,
    );

Map<String, dynamic> _$SpecialMessageToJson(SpecialMessage instance) =>
    <String, dynamic>{
      'text': instance.text,
      'from_user': instance.fromUser,
      'category': _$SpecialMessageTypeEnumMap[instance.category]!,
      'sent_at': instance.sentAt.toIso8601String(),
    };

const _$SpecialMessageTypeEnumMap = {
  SpecialMessageType.intro: 'intro',
  SpecialMessageType.announcement: 'announcement',
  SpecialMessageType.feedback: 'feedback',
};
