// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_event_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UserEvent _$UserEventFromJson(Map<String, dynamic> json) => UserEvent(
      userId: (json['user_id'] as num).toInt(),
      eventId: (json['event_id'] as num).toInt(),
      isOrganizer: json['is_organizer'] as bool? ?? false,
      participation: $enumDecodeNullable(
              _$ParticipationStatusEnumMap, json['participation']) ??
          ParticipationStatus.initial,
      probability: (json['probability'] as num?)?.toInt(),
      replyDate: DateTimeExtension.tryParseUtc(json['reply_date'] as String?),
      lastSeenInfo:
          DateTimeExtension.tryParseUtc(json['last_seen_info'] as String?),
      lastSeenChat:
          DateTimeExtension.tryParseUtc(json['last_seen_chat'] as String?),
      lastSeenGallery:
          DateTimeExtension.tryParseUtc(json['last_seen_gallery'] as String?),
      notifications: json['notifications'] as bool? ?? true,
      hideEvent: json['hide_event'] as bool? ?? false,
    );

Map<String, dynamic> _$UserEventToJson(UserEvent instance) {
  final val = <String, dynamic>{
    'user_id': instance.userId,
    'event_id': instance.eventId,
    'is_organizer': instance.isOrganizer,
    'participation': _$ParticipationStatusEnumMap[instance.participation]!,
  };

  void writeNotNull(String key, dynamic value) {
    if (value != null) {
      val[key] = value;
    }
  }

  writeNotNull('probability', instance.probability);
  writeNotNull('reply_date', instance.replyDate?.toIso8601String());
  writeNotNull('last_seen_info', instance.lastSeenInfo?.toIso8601String());
  writeNotNull('last_seen_chat', instance.lastSeenChat?.toIso8601String());
  writeNotNull(
      'last_seen_gallery', instance.lastSeenGallery?.toIso8601String());
  val['notifications'] = instance.notifications;
  val['hide_event'] = instance.hideEvent;
  return val;
}

const _$ParticipationStatusEnumMap = {
  ParticipationStatus.initial: 'initial',
  ParticipationStatus.yes: 'yes',
  ParticipationStatus.no: 'no',
  ParticipationStatus.maybe: 'maybe',
};
