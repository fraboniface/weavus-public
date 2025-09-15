import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:app/extensions.dart';

part 'media_model.g.dart';

enum MediaVersionType {
  @JsonValue('original')
  original,
  @JsonValue('light')
  light,
  @JsonValue('small')
  thumbnail,
  @JsonValue('cover')
  cover,
  @JsonValue('cover_thumbnail')
  coverThumbnail
}

/// naming it MediaType would be confusing with that of http_parser
enum Medium {
  @JsonValue('image')
  image,
  @JsonValue('video')
  video,
  @JsonValue('audio')
  audio
}

@JsonSerializable(
    fieldRename: FieldRename.snake, includeIfNull: false, createFactory: false)
class MediaVersionCreate {
  MediaVersionCreate(
      {required this.version,
      required this.bytes,
      this.width,
      this.height,
      this.durationMs,
      this.url});

  MediaVersionType version;
  String? url;
  int? width;
  int? height;
  int? durationMs;
  @JsonKey(includeToJson: false)
  Uint8List bytes;

  Map<String, dynamic> toJson() =>
      _$MediaVersionCreateToJson(this)..['size_bytes'] = bytes.length;
}

@JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: false)
class MediaVersion extends Equatable {
  const MediaVersion(
      {required this.id,
      required this.mediaId,
      this.version = MediaVersionType.original,
      required this.url,
      required this.sizeBytes,
      this.width,
      this.height,
      this.durationMs});

  factory MediaVersion.fromJson(Map<String, dynamic> json) =>
      _$MediaVersionFromJson(json);
  Map<String, dynamic> toJson() => _$MediaVersionToJson(this);

  final int id;
  final int mediaId;
  final MediaVersionType version;
  final String url;
  final int sizeBytes;
  final int? width;
  final int? height;
  final int? durationMs;

  String? get objectName => Uri.parse(url).path;

  @override
  List<Object?> get props =>
      [id, mediaId, url, sizeBytes, width, height, durationMs, version];
}

@JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: false)
class Media extends Equatable {
  Media({
    required this.id,
    required this.authorId,
    required this.eventId,
    required this.publicId,
    required this.mediaType,
    required this.uploadedAt,
    required this.takenAt,
    required this.versions,
    this.latitude,
    this.longitude,
    this.inMessage = false,
    this.showInGallery = true,
    this.description,
  }) : assert(versions.containsKey(MediaVersionType.original) ||
            versions.containsKey(MediaVersionType.light));

  factory Media.fromJson(Map<String, dynamic> json) => _$MediaFromJson(json);
  Map<String, dynamic> toJson() => _$MediaToJson(this);

  final int id;
  final int authorId;
  final int eventId;
  final String publicId;
  final Medium mediaType;
  @JsonKey(fromJson: DateTimeExtension.parseUtc)
  final DateTime uploadedAt;
  @JsonKey(fromJson: DateTimeExtension.parseUtc)
  final DateTime takenAt;
  final double? latitude;
  final double? longitude;
  final bool inMessage;
  final bool showInGallery;
  final String? description;
  @JsonKey(fromJson: _versionsFromJson, toJson: _versionsToJson)
  final Map<MediaVersionType, MediaVersion> versions;

  bool get isVideo => mediaType == Medium.video;
  String get extension => (original ?? light)!.url.split('.').last;

  MediaVersion? get original => versions[MediaVersionType.original];
  MediaVersion? get light => versions[MediaVersionType.light];
  MediaVersion? get thumbnail => versions[MediaVersionType.thumbnail];

  @override
  List<Object?> get props => [
        id,
        authorId,
        eventId,
        publicId,
        mediaType,
        takenAt,
        latitude,
        longitude,
        inMessage,
        showInGallery,
        description,
        versions,
      ];

  static Map<MediaVersionType, MediaVersion> _versionsFromJson(
      List<dynamic> data) {
    final vlist = <MediaVersion>[for (var v in data) MediaVersion.fromJson(v)];
    return <MediaVersionType, MediaVersion>{for (var v in vlist) v.version: v};
  }

  static List<dynamic> _versionsToJson(
          Map<MediaVersionType, MediaVersion> versions) =>
      [for (var v in versions.values) v.toJson()];
}
