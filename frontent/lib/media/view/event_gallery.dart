import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:image_picker/image_picker.dart';

import 'package:app/events/events.dart';
import 'package:app/media/media.dart';
import 'package:app/utils.dart';

class EventGallery extends StatelessWidget {
  const EventGallery(
      {super.key,
      required this.eventId,
      this.crossAxisCount = 3,
      this.spacing = 3,
      this.inGeneralGallery = false});
  final int eventId;
  final int crossAxisCount;
  final double spacing;
  final bool inGeneralGallery;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final localization = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    return BlocProvider(
        create: (context) => GalleryCubit(
            eventId: eventId, mediaRepository: context.read<MediaRepository>()),
        child: BlocListener<GalleryCubit, GalleryState>(
            listener: (context, state) {
          switch (state) {
            case MediaUploadFailed _:
              showErrorSnackBar(localization.uploadFailed, messenger, colors);
              break;
            case MediaDeleted _:
              showInfoSnackBar(localization.fileDeleted, messenger);
              break;
            case MediaDeleteFailed _:
              showErrorSnackBar(localization.deleteFailed, messenger, colors);
              break;
            case MediaDownloadComplete _:
              showInfoSnackBar(localization.downloadComplete, messenger);
              break;
            case MediaInvalidFileType _:
              showErrorSnackBar(
                  localization.mediaInvalidFileType, messenger, colors);
            case MediaVideoTooLong _:
              showErrorSnackBar(
                  localization.mediaVideoTooLong(maxVideoDuration),
                  messenger,
                  colors);
            default:
          }
        }, child: Builder(builder: (newContext) {
          final cubitState = newContext.watch<GalleryCubit>().state;
          final mediaList = newContext.select<MediaBloc, List<Media>>(
              (bloc) => (bloc.state.galleries[eventId]?.values.toList()) ?? []);
          final bool isEmpty = mediaList.isEmpty;
          if (!cubitState.showGallery) {
            mediaList.removeWhere((m) => !m.inMessage);
          }
          if (!cubitState.showChat) {
            mediaList.removeWhere((m) => m.inMessage);
          }
          mediaList.sort((a, b) => b.takenAt.compareTo(a.takenAt));
          final grid = GridView.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: spacing,
                  mainAxisSpacing: spacing),
              itemCount: mediaList.length,
              physics: inGeneralGallery
                  ? const NeverScrollableScrollPhysics()
                  : const BouncingScrollPhysics(),
              itemBuilder: (context, index) => GestureDetector(
                  onTap: () {
                    Navigator.push(context,
                        MaterialPageRoute(builder: (context) {
                      return FullScreenGallery(
                          eventId: eventId,
                          mediaList: mediaList,
                          currentIndex: index,
                          galleryCubit: newContext.read<GalleryCubit>());
                    }));
                  },
                  child: Hero(
                      tag: mediaList[index].id,
                      flightShuttleBuilder: (flightContext,
                              animation,
                              flightDirection,
                              fromHeroContext,
                              toHeroContext) =>
                          Thumbnail(mediaList[index], showDuration: false),
                      child: Thumbnail(mediaList[index]))));
          if (inGeneralGallery) return grid;
          return Scaffold(
              body: Stack(children: [
                isEmpty
                    ? Center(
                        child: Padding(
                            padding: const EdgeInsets.all(50),
                            child: EventGalleryPlaceholder(eventId: eventId)))
                    : grid,
                const Positioned(top: 0, child: UploadProgress()),
                if (!isEmpty)
                  Positioned(
                      bottom: 10,
                      left: 10,
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Padding(padding: EdgeInsets.all(5)),
                            FilterChip(
                              shape: const StadiumBorder(),
                              label: Text(
                                localization.galleryTab,
                                style: TextStyle(
                                    color: cubitState.showGallery
                                        ? Theme.of(context)
                                            .colorScheme
                                            .onSecondaryContainer
                                        : null),
                              ),
                              selected: cubitState.showGallery,
                              onSelected: (value) {
                                newContext
                                    .read<GalleryCubit>()
                                    .toggleGalleryFilter();
                              },
                            ),
                            const Padding(padding: EdgeInsets.all(5)),
                            FilterChip(
                              shape: const StadiumBorder(),
                              label: Text(localization.eventChatTab,
                                  style: TextStyle(
                                      color: cubitState.showChat
                                          ? Theme.of(context)
                                              .colorScheme
                                              .onSecondaryContainer
                                          : null)),
                              selected: cubitState.showChat,
                              onSelected: (value) {
                                newContext
                                    .read<GalleryCubit>()
                                    .toggleChatFilter();
                              },
                            )
                          ])),
              ]),
              floatingActionButton: EventGalleryFab(eventId: eventId));
        })));
  }
}

class EventGalleryFab extends StatelessWidget {
  const EventGalleryFab({super.key, required this.eventId});
  final int eventId;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Align(
        alignment: Alignment.bottomRight,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            FloatingActionButton.small(
                heroTag: null,
                backgroundColor: colors.secondaryContainer,
                foregroundColor: colors.onSecondaryContainer,
                onPressed: () {
                  final publicId = context
                      .read<EventsBloc>()
                      .state
                      .events[eventId]
                      ?.publicId;
                  if (publicId == null) return;
                  pickAndShareFiles(context, publicId, useCamera: true);
                },
                child: const Icon(Icons.photo_camera)),
            const Padding(padding: EdgeInsets.only(top: 10)),
            FloatingActionButton(
                heroTag: null,
                onPressed: () {
                  final publicId = context
                      .read<EventsBloc>()
                      .state
                      .events[eventId]
                      ?.publicId;
                  if (publicId == null) return;
                  pickAndShareFiles(context, publicId, useCamera: false);
                },
                child: const Icon(Icons.image)),
          ],
        ));
  }
}

class EventGalleryPlaceholder extends StatelessWidget {
  const EventGalleryPlaceholder({super.key, required this.eventId});
  final int eventId;

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.tonalIcon(
          onPressed: () async {
            final publicId =
                context.read<EventsBloc>().state.events[eventId]?.publicId;
            if (publicId == null) return;
            pickAndShareFiles(context, publicId, useCamera: true);
          },
          label: Text(localization.profilePictureCamera),
          icon: const Icon(Icons.photo_camera),
        ),
        const Padding(padding: EdgeInsets.only(top: 5)),
        FilledButton.icon(
            onPressed: () {
              final publicId =
                  context.read<EventsBloc>().state.events[eventId]?.publicId;
              if (publicId == null) return;
              pickAndShareFiles(context, publicId, useCamera: false);
            },
            label: Text(localization.profilePictureGallery),
            icon: const Icon(Icons.image),
            style: ButtonStyle(
                backgroundColor: WidgetStatePropertyAll(
                    Theme.of(context).colorScheme.primaryContainer),
                foregroundColor: WidgetStatePropertyAll(
                    Theme.of(context).colorScheme.onPrimaryContainer))),
      ],
    );
  }
}

void pickAndShareFiles(BuildContext context, String eventPublicId,
    {bool useCamera = false}) async {
  final cubit = context.read<GalleryCubit>();
  final loc = AppLocalizations.of(context)!;

  final List<XFile> files;
  try {
    if (useCamera) {
      var file = await ImagePicker().pickImage(source: ImageSource.camera);
      if (file == null) return;
      files = [file];
    } else {
      files = await ImagePicker().pickMultipleMedia();
    }
    if (files.isNotEmpty) {
      cubit.shareMultipleMedia(
          eventPublicId: eventPublicId,
          files: files,
          notificationTitle: loc.mediaUploadingNotificationTitle,
          notificationBody: loc.mediaUploadingNotificationBody);
    }
  } on PlatformException {
    if (context.mounted) {
      openMediaPlatformExceptionDialog(context: context, useCamera: useCamera);
    }
  }
}
