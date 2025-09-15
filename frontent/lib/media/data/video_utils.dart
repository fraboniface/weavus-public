import 'dart:developer';
import 'dart:io';

import 'package:ffmpeg_kit_flutter_min_gpl/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_min_gpl/ffprobe_kit.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_video_info/flutter_video_info.dart';
import 'package:http_parser/http_parser.dart';

import 'package:app/media/media.dart';

/// Converts a video file to media versions ready for uploaded:
/// - if [includeHD] is true, the original version in full resolution
///   Full-resolution videos are very heavy and take a long time to load
/// - a lighter version of maximum dimension [maxLightDimVideo]
/// - a thumbnail of max dimension [maxThumbnailDim]
///
/// HEVC/H265 videos are converted to H264 for wider compatibility.
Future<List<MediaVersionCreate>> fileToVideoVersions(XFile file,
    {bool includeHD = false}) async {
  const codecString = 'libx264';
  // commented code can be used if we want to keep the HEVC codec
  //final codec = await getVideoCodec(file.path);
  //final codecString = codec == 'h265' || codec == 'hevc' ? 'libx265' : 'libx264';

  MediaVersionCreate? original;
  if (includeHD) {
    // Create original version. This can take a long time.
    var path = file.path;
    if (codecString == 'libx264' &&
        path.split('.').last.toLowerCase() == 'mov') {
      final target = '${path.substring(0, path.length - 4)}.mp4';
      file = await convertToH264(path, target);
    }
    final metadata = await getVideoInformation(file.path);

    original = MediaVersionCreate(
        version: MediaVersionType.original,
        bytes: await file.readAsBytes(),
        width: metadata.width,
        height: metadata.height,
        durationMs: metadata.durationMs);
  }

  // create light version
  final lightPath = '${file.path.substring(0, file.path.length - 4)}_light.mp4';
  await createLightVideo(
      source: file.path,
      target: lightPath,
      maxDim: maxLightDimVideo,
      codec: codecString,
      videoBitrate: videoBitrate,
      audioBitrate: audioBitrate);

  final lightMetadata = await getVideoInformation(lightPath);
  if (lightMetadata.durationMs! > maxVideoDuration.inMilliseconds) {
    throw VideoTooLongException();
  }

  final lightFile = File(lightPath);
  final light = MediaVersionCreate(
      version: MediaVersionType.light,
      bytes: await lightFile.readAsBytes(),
      width: lightMetadata.width,
      height: lightMetadata.height,
      durationMs: lightMetadata.durationMs);

  // create thumbnail
  final thumbnailPath =
      '${file.path.substring(0, file.path.length - 4)}_thumbnail.jpg';
  await getVideoThumbnail(lightPath, thumbnailPath);
  final thumbnailBytes = await File(thumbnailPath).readAsBytes();
  final thumbnailImage =
      await decodeImage(thumbnailBytes, MediaType('image', 'jpeg'));

  final thumbnail = MediaVersionCreate(
      version: MediaVersionType.thumbnail,
      bytes: thumbnailBytes,
      width: thumbnailImage.width,
      height: thumbnailImage.height);

  if (includeHD && original != null) {
    return [original, light, thumbnail];
  } else {
    return [light, thumbnail];
  }
}

Future<void> getVideoThumbnail(String source, String target) async {
  final cmd = "-i $source -vframes 1 $target";
  await FFmpegKit.execute(cmd);
}

Future<({DateTime? takenAt, int? durationMs, int? height, int? width})>
    getVideoInformation(String path) async {
  final videoInfo = FlutterVideoInfo();
  final VideoData? info = await videoInfo.getVideoInfo(path);
  var takenAt = DateTime.tryParse(info?.date ?? '');
  if (Platform.isIOS) {
    takenAt = takenAt?.toUtc();
  }
  return (
    takenAt: takenAt,
    durationMs: info?.duration?.round(),
    width: info?.width,
    height: info?.height
  );
}

Future<void> createLightVideo(
    {required String source,
    required String target,
    required int maxDim,
    String codec = 'libx264',
    String? videoBitrate,
    String? audioBitrate}) async {
  // scaleArg from https://superuser.com/questions/1545075/how-do-i-scale-a-video-with-ffmpeg-based-on-the-long-dimension
  final scaleArg =
      'w="if(gt(iw\\,ih)\\,$maxDim\\,-2)":h="if(gt(iw\\,ih)\\,-2\\,$maxDim)"';
  final vbString = videoBitrate != null ? '-b:v $videoBitrate' : '';
  final abString = audioBitrate != null ? '-b:a $audioBitrate' : '';
  final cmd =
      '-i $source -vf scale=$scaleArg $vbString $abString -c:v $codec -c:a copy $target';
  await FFmpegKit.execute(cmd);
}

Future<XFile> convertToH264(String source, String target) async {
  final cmd = '-i $source -c:v libx264 -c:a copy $target';
  await FFmpegKit.execute(cmd);
  return XFile(target);
}

/// Gets the video codec.
///
/// Used only if we decide to upload HEVC videos without converting them to H264.
Future<String?> getVideoCodec(String videoPath) async {
  return FFprobeKit.getMediaInformation(videoPath).then((session) {
    final mediaInformation = session.getMediaInformation();
    final streams = mediaInformation?.getStreams();
    if (streams != null && streams.isNotEmpty) {
      final videoStreams =
          streams.where((stream) => stream.getType() == 'video');
      if (videoStreams.isNotEmpty) {
        // Assuming you are interested in the first video stream
        return videoStreams.first.getCodec();
      } else {
        log("Video codec: No video stream found in the file.");
      }
    } else {
      log("Video codec: Failed to retrieve stream information.");
    }
    return null;
  }).catchError((error) {
    log("Error retrieving media information: $error", error: error);
    return 'Error';
  });
}

Future<void> removeVideoMetadata(String source, String target) async {
  await FFmpegKit.execute(
      "-i $source -map_metadata -1 -c:v copy -c:a copy $target");
}
