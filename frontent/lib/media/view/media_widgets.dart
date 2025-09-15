import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:app/general/wrappers.dart';
import 'package:app/media/media.dart';

class Thumbnail extends StatelessWidget {
  const Thumbnail(this.media, {super.key, this.showDuration = true});
  final Media media;

  /// Flag to treat video thumbnails as image thumbnails during Hero animations.
  /// The Row containing the duration text overflows otherwise.
  final bool showDuration;

  @override
  Widget build(BuildContext context) {
    return media.isVideo && showDuration
        ? VideoThumbnail(media)
        : CachedNetworkImage(
            fit: BoxFit.cover,
            imageUrl: (media.thumbnail ?? media.light ?? media.original)!.url,
            placeholder: (context, url) =>
                Icon(Icons.image, color: Theme.of(context).disabledColor),
            errorWidget: (context, url, error) =>
                const Icon(Icons.error, color: Colors.red),
          );
  }
}

class VideoThumbnail extends StatelessWidget {
  const VideoThumbnail(this.media,
      {super.key, this.stackFit = StackFit.expand, this.loading = false});
  final Media media;
  final StackFit stackFit;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    Duration duration = Duration(milliseconds: media.light!.durationMs!);
    final seconds = duration.inSeconds % 60;
    final durationText =
        "${duration.inMinutes}:${seconds < 10 ? 0 : ''}$seconds ";

    return Stack(fit: stackFit, children: [
      CachedNetworkImage(
        imageUrl: media.thumbnail!.url,
        fit: BoxFit.cover,
        placeholder: (context, url) =>
            Icon(Icons.play_arrow, color: Theme.of(context).disabledColor),
        errorWidget: (context, url, error) => const Icon(
          Icons.error,
          color: Colors.red,
        ),
      ),
      Align(
          alignment: Alignment.bottomLeft,
          child: DecoratedBox(
              decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.6),
                  shape: BoxShape.rectangle,
                  borderRadius: BorderRadius.circular(5)),
              child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Icon(Icons.play_arrow, color: Colors.white, size: 20),
                    Text(durationText,
                        style: const TextStyle(color: Colors.white))
                  ]))),
      loading
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : const SizedBox.shrink()
    ]);
  }
}

class IncreasingQualityImage extends StatelessWidget {
  const IncreasingQualityImage(this.media, {super.key, this.hd = false});
  final Media media;
  final bool hd;

  @override
  Widget build(BuildContext context) {
    final sdImage = CachedNetworkImage(
        fit: BoxFit.contain,
        imageUrl: (media.light ?? media.original)!.url,
        placeholder: (context, url) => CachedNetworkImage(
            fit: BoxFit.contain,
            imageUrl: (media.thumbnail ?? media.light ?? media.original)!.url));
    return hd && media.original != null
        ? CachedNetworkImage(
            imageUrl: media.original!.url,
            fit: BoxFit.contain,
            placeholder: (context, url) => Stack(children: [
                  sdImage,
                  const Center(child: CircularProgressIndicator())
                ]))
        : sdImage;
  }
}

class UploadProgress extends StatelessWidget {
  const UploadProgress({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GalleryCubit, GalleryState>(builder: (context, state) {
      if (state is MediaUploadProgress) {
        return SizedBox(
            width: MediaQuery.of(context).size.width,
            child: const ColorSwap(child: LinearProgressIndicator()));
      } else {
        return const SizedBox.shrink();
      }
    });
  }
}
