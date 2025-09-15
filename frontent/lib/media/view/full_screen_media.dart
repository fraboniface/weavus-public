import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:video_player/video_player.dart';

import 'package:app/media/media.dart';
import 'package:app/utils.dart';

class FullScreenMedia extends StatefulWidget {
  const FullScreenMedia({
    super.key,
    required this.media,
    required this.galleryCubit,
    this.version = MediaVersionType.light,
  });
  final Media media;
  final MediaVersionType version;
  final GalleryCubit galleryCubit;

  @override
  State<FullScreenMedia> createState() => _FullScreenMediaState();
}

class _FullScreenMediaState extends State<FullScreenMedia> {
  VideoPlayerController? _video;
  ChewieController? _chewie;
  Future<ChewieController>? _chewieFuture;

  @override
  void initState() {
    super.initState();
    if (widget.media.isVideo) {
      _video =
          VideoPlayerController.networkUrl(Uri.parse(widget.media.light!.url));
      _chewieFuture = _createChewieController();
    }
  }

  @override
  void dispose() {
    if (widget.media.isVideo) {
      _video!.dispose();
      _chewie?.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final version = widget.version == MediaVersionType.light
        ? widget.media.light
        : widget.media.original;
    final colors = Theme.of(context).colorScheme;
    final localization = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    return BlocProvider.value(
      value: widget.galleryCubit,
      child: BlocListener<GalleryCubit, GalleryState>(
          listener: (context, state) {
            switch (state) {
              case MediaDownloadError _:
                showErrorSnackBar(
                    localization.downloadFailed, messenger, colors);
                break;
              case MediaDeleted _:
                Navigator.pop(context);
                break;
              default:
            }
          },
          child: widget.media.isVideo
              ? FutureBuilder(
                  future: _chewieFuture,
                  builder: (context, snapshot) => snapshot.hasData
                      ? Chewie(controller: _chewie!)
                      : VideoThumbnail(widget.media,
                          stackFit: StackFit.passthrough, loading: true))
              : IncreasingQualityImage(widget.media,
                  hd: version?.version == MediaVersionType.original)),
    );
  }

  Future<ChewieController> _createChewieController() async {
    await _video!.initialize();
    _chewie =
        ChewieController(videoPlayerController: _video!, showOptions: false);
    return _chewie!;
  }
}
