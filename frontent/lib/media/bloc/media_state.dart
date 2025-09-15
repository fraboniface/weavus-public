part of 'media_bloc.dart';

class MediaState extends Equatable {
  const MediaState([this.galleries = const {}]);
  final Map<int, Map<int, Media>> galleries;

  @override
  List<Object> get props => [galleries];

  MediaState copyWith(Map<int, Map<int, Media>> galleries) =>
      MediaState(galleries);

  MediaState addElement(Media media) =>
      copyWith(Map<int, Map<int, Media>>.of(galleries)
        ..update(media.eventId,
            (value) => Map<int, Media>.of(value)..addAll({media.id: media}),
            ifAbsent: () => {media.id: media}));

  MediaState removeElement(int mediaId, [int? eventId]) {
    if (eventId != null) {
      if (!galleries.containsKey(eventId)) return this;
      return copyWith(Map<int, Map<int, Media>>.of(galleries)
        ..update(
            eventId,
            (eventGallery) =>
                Map<int, Media>.of(eventGallery)..remove(mediaId)));
    } else {
      return copyWith(galleries.map((eventId, eventGallery) => eventGallery
              .containsKey(mediaId)
          ? MapEntry(eventId, Map<int, Media>.of(eventGallery)..remove(mediaId))
          : MapEntry(eventId, eventGallery)));
    }
  }

  Media? getMediaWithId({required int eventId, required int mediaId}) =>
      galleries[eventId]?[mediaId];

  int mediaSince(int eventId, DateTime? dt,
      {required int currentUserId, required int? coverId}) {
    final gallery = galleries[eventId];
    if (gallery == null || gallery.isEmpty) {
      return 0;
    } else if (dt == null) {
      return gallery.values.where((m) => m.id != coverId).length;
    } else {
      return gallery.values
          .where((m) =>
              m.id != coverId &&
              m.uploadedAt.isAfter(dt) &&
              m.authorId != currentUserId &&
              !m.inMessage)
          .length;
    }
  }
}
