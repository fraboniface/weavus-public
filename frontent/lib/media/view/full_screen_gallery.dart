import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:intl/intl.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';

import 'package:app/events/events.dart';
import 'package:app/media/media.dart';
import 'package:app/users/users.dart';
import 'package:app/utils.dart';

class FullScreenGallery extends StatefulWidget {
  const FullScreenGallery(
      {super.key,
      required this.eventId,
      required this.mediaList,
      required this.currentIndex,
      required this.galleryCubit});
  final int eventId;
  final List<Media> mediaList;
  final int currentIndex;
  final GalleryCubit galleryCubit;

  @override
  State<FullScreenGallery> createState() => _FullScreenGalleryState();
}

class _FullScreenGalleryState extends State<FullScreenGallery> {
  late PageController _pageController;
  late Media _media;
  late MediaVersionType _version;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: widget.currentIndex);
    _media = widget.mediaList[widget.currentIndex];
    _version = MediaVersionType.light;
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final dateFormatter = DateFormat.yMMMEd(locale);
    final timeFormatter = DateFormat.Hm(locale);
    final dt = _media.takenAt.toLocal();
    final dtString = "${dateFormatter.format(dt)} ${timeFormatter.format(dt)}";
    return BlocProvider.value(
        value: widget.galleryCubit,
        child: Scaffold(
            backgroundColor: Colors.black,
            body: SafeArea(
              child: Column(children: [
                Padding(
                    padding: const EdgeInsets.all(15.0),
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          ContactDetails(
                              userId: _media.authorId,
                              child: UserAvatar(_media.authorId, radius: 20)),
                          Text(dtString,
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: Theme.of(context)
                                      .textTheme
                                      .titleMedium!
                                      .fontSize)),
                          const CloseButton(color: Colors.white)
                        ])),
                Expanded(
                    child: PhotoViewGallery.builder(
                        itemCount: widget.mediaList.length,
                        scrollPhysics: const BouncingScrollPhysics(),
                        pageController: _pageController,
                        builder: (context, index) =>
                            PhotoViewGalleryPageOptions.customChild(
                              minScale: PhotoViewComputedScale.contained,
                              initialScale: PhotoViewComputedScale.contained,
                              heroAttributes:
                                  PhotoViewHeroAttributes(tag: _media.id),
                              child: FullScreenMedia(
                                  media: widget.mediaList[index],
                                  version: _version,
                                  galleryCubit: widget.galleryCubit),
                            ),
                        onPageChanged: (index) {
                          setState(() {
                            _media = widget.mediaList[index];
                            _version = MediaVersionType.light;
                          });
                        },
                        loadingBuilder: (context, event) => const Center(
                                child: SizedBox(
                              width: 20.0,
                              height: 20.0,
                              child: CircularProgressIndicator(),
                            )),
                        backgroundDecoration:
                            const BoxDecoration(color: Colors.black))),
                Padding(
                    padding: const EdgeInsets.all(15.0),
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _media.isVideo ||
                                  _media.original == null ||
                                  _media.light == null
                              ? const SizedBox.shrink()
                              : SegmentedButton<MediaVersionType>(
                                  segments: const [
                                    ButtonSegment<MediaVersionType>(
                                        value: MediaVersionType.light,
                                        label: Text('SD')),
                                    ButtonSegment<MediaVersionType>(
                                        value: MediaVersionType.original,
                                        label: Text('HD'))
                                  ],
                                  selected: {_version},
                                  onSelectionChanged:
                                      (Set<MediaVersionType> newSelection) {
                                    setState(() {
                                      _version = newSelection.first;
                                    });
                                  },
                                  showSelectedIcon: false,
                                  style: ButtonStyle(backgroundColor:
                                      WidgetStateProperty.resolveWith<Color>(
                                    (Set<WidgetState> states) {
                                      if (states
                                          .contains(WidgetState.selected)) {
                                        return Colors.white;
                                      }
                                      return Theme.of(context).disabledColor;
                                    },
                                  ), foregroundColor:
                                      WidgetStateProperty.resolveWith<Color>(
                                    (Set<WidgetState> states) {
                                      if (states
                                          .contains(WidgetState.selected)) {
                                        return Colors.black;
                                      }
                                      return Colors.grey;
                                    },
                                  )),
                                ),
                          MediaOptionsButton(
                              galleryCubit: widget.galleryCubit, media: _media)
                        ]))
              ]),
            )));
  }
}

class MediaOptionsButton extends StatelessWidget {
  const MediaOptionsButton(
      {super.key, required this.media, required this.galleryCubit});
  final Media media;
  final GalleryCubit galleryCubit;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final localization = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    return BlocListener<EventsBloc, EventsState>(
        listenWhen: (previous, current) => previous.status != current.status,
        listener: (context, state) {
          switch (state.status) {
            case EventStatus.updated:
              showInfoSnackBar(localization.eventUpdated, messenger);
              break;
            case EventStatus.updateFailed:
              showErrorSnackBar(
                  localization.eventUpdateFailed, messenger, colors);
              break;
            default:
          }
        },
        child:
            BlocBuilder<GalleryCubit, GalleryState>(builder: (context, state) {
          if (state is MediaDownloadProgress && state.mediaId == media.id) {
            return CircularProgressIndicator(value: state.downloadProgress);
          }
          return MenuAnchor(
              builder: (context, controller, child) => IconButton(
                    color: Colors.white,
                    icon: const Icon(Icons.more_vert, size: 30),
                    onPressed: () {
                      if (controller.isOpen) {
                        controller.close();
                      } else {
                        controller.open();
                      }
                    },
                  ),
              menuChildren: [
                BlocSelector<EventsBloc, EventsState, bool>(
                    selector: (state) =>
                        state.events[media.eventId]?.coverMediaId == media.id,
                    builder: (tempContext, isCover) => media.mediaType !=
                            Medium.image
                        ? const SizedBox.shrink()
                        : MenuItemButton(
                            onPressed: () => context.read<EventsBloc>().add(
                                SetCoverImage(
                                    media.eventId, isCover ? null : media.id)),
                            child: Text(isCover
                                ? localization.removeFromCover
                                : localization.setAsCoverImage))),
                media.authorId !=
                        context.read<UsersBloc>().state.currentUser?.id
                    ? const SizedBox.shrink()
                    : MenuItemButton(
                        onPressed: () async {
                          final localization = AppLocalizations.of(context);
                          await showDialog(
                              context: context,
                              builder: (dialogContext) => SimpleDialog(
                                      title: Text(localization!.deleteMedia),
                                      children: <Widget>[
                                        SimpleDialogOption(
                                            onPressed: () {
                                              galleryCubit
                                                  .deleteMedia(media.id);
                                              Navigator.pop(dialogContext);
                                            },
                                            child: Text(localization
                                                .deleteMediaConfirm))
                                      ]));
                        },
                        child: Text(localization.delete)),
                MenuItemButton(
                    onPressed: () {
                      final event = context
                          .read<EventsBloc>()
                          .state
                          .events[media.eventId];
                      if (event != null) {
                        galleryCubit.downloadMedia(media, event.title);
                      }
                    },
                    child: Text(localization.download)),
              ]);
        }));
  }
}
