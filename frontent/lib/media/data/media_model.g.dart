// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'media_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Map<String, dynamic> _$MediaVersionCreateToJson(MediaVersionCreate instance) {
  final val = <String, dynamic>{
    'version': _$MediaVersionTypeEnumMap[instance.version]!,
  };

  void writeNotNull(String key, dynamic value) {
    if (value != null) {
      val[key] = value;
    }
  }

  writeNotNull('url', instance.url);
  writeNotNull('width', instance.width);
  writeNotNull('height', instance.height);
  writeNotNull('duration_ms', instance.durationMs);
  return val;
}

const _$MediaVersionTypeEnumMap = {
  MediaVersionType.original: 'original',
  MediaVersionType.light: 'light',
  MediaVersionType.thumbnail: 'small',
  MediaVersionType.cover: 'cover',
  MediaVersionType.coverThumbnail: 'cover_thumbnail',
};

MediaVersion _$MediaVersionFromJson(Map<String, dynamic> json) => MediaVersion(
      id: (json['id'] as num).toInt(),
      mediaId: (json['media_id'] as num).toInt(),
      version:
          $enumDecodeNullable(_$MediaVersionTypeEnumMap, json['version']) ??
              MediaVersionType.original,
      url: json['url'] as String,
      sizeBytes: (json['size_bytes'] as num).toInt(),
      width: (json['width'] as num?)?.toInt(),
      height: (json['height'] as num?)?.toInt(),
      durationMs: (json['duration_ms'] as num?)?.toInt(),
    );

Map<String, dynamic> _$MediaVersionToJson(MediaVersion instance) {
  final val = <String, dynamic>{
    'id': instance.id,
    'media_id': instance.mediaId,
    'version': _$MediaVersionTypeEnumMap[instance.version]!,
    'url': instance.url,
    'size_bytes': instance.sizeBytes,
  };

  void writeNotNull(String key, dynamic value) {
    if (value != null) {
      val[key] = value;
    }
  }

  writeNotNull('width', instance.width);
  writeNotNull('height', instance.height);
  writeNotNull('duration_ms', instance.durationMs);
  return val;
}

Media _$MediaFromJson(Map<String, dynamic> json) => Media(
      id: (json['id'] as num).toInt(),
      authorId: (json['author_id'] as num).toInt(),
      eventId: (json['event_id'] as num).toInt(),
      publicId: json['public_id'] as String,
      mediaType: $enumDecode(_$MediumEnumMap, json['media_type']),
      uploadedAt: DateTimeExtension.parseUtc(json['uploaded_at'] as String),
      takenAt: DateTimeExtension.parseUtc(json['taken_at'] as String),
      versions: Media._versionsFromJson(json['versions'] as List),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      inMessage: json['in_message'] as bool? ?? false,
      showInGallery: json['show_in_gallery'] as bool? ?? true,
      description: json['description'] as String?,
    );

Map<String, dynamic> _$MediaToJson(Media instance) {
  final val = <String, dynamic>{
    'id': instance.id,
    'author_id': instance.authorId,
    'event_id': instance.eventId,
    'public_id': instance.publicId,
    'media_type': _$MediumEnumMap[instance.mediaType]!,
    'uploaded_at': instance.uploadedAt.toIso8601String(),
    'taken_at': instance.takenAt.toIso8601String(),
  };

  void writeNotNull(String key, dynamic value) {
    if (value != null) {
      val[key] = value;
    }
  }

  writeNotNull('latitude', instance.latitude);
  writeNotNull('longitude', instance.longitude);
  val['in_message'] = instance.inMessage;
  val['show_in_gallery'] = instance.showInGallery;
  writeNotNull('description', instance.description);
  val['versions'] = Media._versionsToJson(instance.versions);
  return val;
}

const _$MediumEnumMap = {
  Medium.image: 'image',
  Medium.video: 'video',
  Medium.audio: 'audio',
};
