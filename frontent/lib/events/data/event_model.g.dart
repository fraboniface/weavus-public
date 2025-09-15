// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'event_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Event _$EventFromJson(Map<String, dynamic> json) => Event(
      id: (json['id'] as num).toInt(),
      publicId: Event._publicIdFromJson(json['public_id']),
      title: json['title'] as String,
      createdAt: DateTimeExtension.parseUtc(json['created_at'] as String),
      currency: json['currency'] as String? ?? 'EUR',
      isGroup: json['is_group'] as bool? ?? false,
      parentId: (json['parent_id'] as num?)?.toInt(),
      coverMediaId: (json['cover_media_id'] as num?)?.toInt(),
      lastUpdated:
          DateTimeExtension.tryParseUtc(json['last_updated'] as String?),
      updatedById: (json['updated_by_id'] as num?)?.toInt(),
      description: json['description'] as String?,
      location: json['location'] as String?,
      start: json['start'] == null
          ? null
          : DateTime.parse(json['start'] as String),
      end: json['end'] == null ? null : DateTime.parse(json['end'] as String),
      allDay: json['all_day'] as bool? ?? false,
      centralized: json['centralized'] as bool? ?? true,
      guestsCanInvite: json['guests_can_invite'] as bool? ?? true,
      guestsCanSeeGuests: json['guests_can_see_guests'] as bool? ?? true,
      guestsCanSendMessages: json['guests_can_send_messages'] as bool? ?? true,
      users: (json['users'] as List<dynamic>?)
              ?.map((e) => User.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );

Map<String, dynamic> _$EventToJson(Event instance) {
  final val = <String, dynamic>{
    'id': instance.id,
  };

  void writeNotNull(String key, dynamic value) {
    if (value != null) {
      val[key] = value;
    }
  }

  writeNotNull('parent_id', instance.parentId);
  val['is_group'] = instance.isGroup;
  val['public_id'] = instance.publicId;
  val['title'] = instance.title;
  writeNotNull('cover_media_id', instance.coverMediaId);
  val['created_at'] = instance.createdAt.toIso8601String();
  writeNotNull('last_updated', instance.lastUpdated?.toIso8601String());
  writeNotNull('updated_by_id', instance.updatedById);
  writeNotNull('description', instance.description);
  writeNotNull('location', instance.location);
  writeNotNull('start', instance.start?.toIso8601String());
  writeNotNull('end', instance.end?.toIso8601String());
  val['all_day'] = instance.allDay;
  val['centralized'] = instance.centralized;
  val['guests_can_invite'] = instance.guestsCanInvite;
  val['guests_can_see_guests'] = instance.guestsCanSeeGuests;
  val['guests_can_send_messages'] = instance.guestsCanSendMessages;
  val['users'] = instance.users;
  val['currency'] = instance.currency;
  return val;
}

EventModel _$EventModelFromJson(Map<String, dynamic> json) => EventModel(
      id: (json['id'] as num).toInt(),
      publicId: Event._publicIdFromJson(json['public_id']),
      title: json['title'] as String,
      createdAt: DateTimeExtension.parseUtc(json['created_at'] as String),
      currency: json['currency'] as String,
      isGroup: json['is_group'] as bool,
      parentId: (json['parent_id'] as num?)?.toInt(),
      coverMediaId: (json['cover_media_id'] as num?)?.toInt(),
      description: json['description'] as String?,
      location: json['location'] as String?,
      start: json['start'] == null
          ? null
          : DateTime.parse(json['start'] as String),
      end: json['end'] == null ? null : DateTime.parse(json['end'] as String),
      users: (json['users'] as List<dynamic>?)
              ?.map((e) => User.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      lastUpdated:
          DateTimeExtension.tryParseUtc(json['last_updated'] as String?),
      updatedById: (json['updated_by_id'] as num?)?.toInt(),
      allDay: json['all_day'] as bool? ?? false,
      centralized: json['centralized'] as bool? ?? true,
      guestsCanInvite: json['guests_can_invite'] as bool? ?? true,
      guestsCanSeeGuests: json['guests_can_see_guests'] as bool? ?? true,
      guestsCanSendMessages: json['guests_can_send_messages'] as bool? ?? true,
      cover: json['cover'] == null
          ? null
          : Media.fromJson(json['cover'] as Map<String, dynamic>),
      eventUsers: json['event_users'] == null
          ? const {}
          : EventModel._eventUsersFromJson(json['event_users'] as List),
      messages: (json['messages'] as List<dynamic>?)
              ?.map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      media: json['media'] == null
          ? const {}
          : EventModel._mediaMapFromJson(json['media'] as List),
      expenses: json['expenses'] == null
          ? const {}
          : EventModel._expensesFromJson(json['expenses'] as List),
      polls: json['polls'] == null
          ? const {}
          : EventModel._pollsFromJson(json['polls'] as List),
    );
