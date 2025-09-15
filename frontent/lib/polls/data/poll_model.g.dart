// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'poll_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Poll _$PollFromJson(Map<String, dynamic> json) => Poll(
      id: (json['id'] as num).toInt(),
      eventId: (json['event_id'] as num).toInt(),
      creatorId: (json['creator_id'] as num).toInt(),
      createdAt: DateTimeExtension.parseUtc(json['created_at'] as String),
      title: json['title'] as String,
      pollType: $enumDecodeNullable(_$PollTypeEnumMap, json['poll_type']) ??
          PollType.standard,
      multipleChoice: json['multiple_choice'] as bool? ?? true,
      quantified: json['quantified'] as bool? ?? false,
      anonymous: json['anonymous'] as bool? ?? false,
      openedAt: DateTimeExtension.tryParseUtc(json['opened_at'] as String?),
      closedAt: DateTimeExtension.tryParseUtc(json['closed_at'] as String?),
      options: json['options'] == null
          ? const {}
          : Poll._optionsFromJson(json['options'] as List),
    );

Map<String, dynamic> _$PollToJson(Poll instance) {
  final val = <String, dynamic>{
    'id': instance.id,
    'event_id': instance.eventId,
    'creator_id': instance.creatorId,
    'created_at': instance.createdAt.toIso8601String(),
    'title': instance.title,
    'poll_type': _$PollTypeEnumMap[instance.pollType]!,
    'multiple_choice': instance.multipleChoice,
    'quantified': instance.quantified,
    'anonymous': instance.anonymous,
  };

  void writeNotNull(String key, dynamic value) {
    if (value != null) {
      val[key] = value;
    }
  }

  writeNotNull('opened_at', instance.openedAt?.toIso8601String());
  writeNotNull('closed_at', instance.closedAt?.toIso8601String());
  val['options'] = Poll._optionsToJson(instance.options);
  return val;
}

const _$PollTypeEnumMap = {
  PollType.standard: 'standard',
  PollType.date: 'date',
  PollType.notes: 'notes',
  PollType.todo: 'todo',
  PollType.teams: 'teams',
};

PollOption _$PollOptionFromJson(Map<String, dynamic> json) => PollOption(
      id: (json['id'] as num).toInt(),
      pollId: (json['poll_id'] as num).toInt(),
      name: json['name'] as String,
      status: $enumDecodeNullable(_$PollOptionStatusEnumMap, json['status']) ??
          PollOptionStatus.initial,
      votes: json['votes'] == null
          ? const {}
          : PollOption._votesFromJson(json['votes'] as List),
      description: json['description'] as String?,
      location: json['location'] as String?,
      url: json['url'] as String?,
      imageUrl: json['image_url'] as String?,
      price: (json['price'] as num?)?.toDouble(),
      currency: json['currency'] as String?,
      start: json['start'] == null
          ? null
          : DateTime.parse(json['start'] as String),
      end: json['end'] == null ? null : DateTime.parse(json['end'] as String),
      quantity: (json['quantity'] as num?)?.toInt(),
    );

Map<String, dynamic> _$PollOptionToJson(PollOption instance) {
  final val = <String, dynamic>{
    'id': instance.id,
    'poll_id': instance.pollId,
    'name': instance.name,
    'status': _$PollOptionStatusEnumMap[instance.status]!,
    'votes': PollOption._votesToJson(instance.votes),
  };

  void writeNotNull(String key, dynamic value) {
    if (value != null) {
      val[key] = value;
    }
  }

  writeNotNull('description', instance.description);
  writeNotNull('location', instance.location);
  writeNotNull('url', instance.url);
  writeNotNull('image_url', instance.imageUrl);
  writeNotNull('price', instance.price);
  writeNotNull('currency', instance.currency);
  writeNotNull('start', instance.start?.toIso8601String());
  writeNotNull('end', instance.end?.toIso8601String());
  writeNotNull('quantity', instance.quantity);
  return val;
}

const _$PollOptionStatusEnumMap = {
  PollOptionStatus.initial: 'initial',
  PollOptionStatus.selected: 'selected',
  PollOptionStatus.discarded: 'discarded',
};
