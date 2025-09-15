import 'package:equatable/equatable.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';

import 'package:app/events/events.dart';
import 'package:app/media/media.dart';
import 'package:app/general/global_sync_repository.dart';

part 'media_event.dart';
part 'media_state.dart';

class MediaBloc extends HydratedBloc<MediaEvent, MediaState> {
  MediaBloc(
      {required MediaRepository mediaRepository,
      required EventsRepository eventsRepository,
      required GlobalSyncRepository globalSyncRepository})
      : _globalSyncRepository = globalSyncRepository,
        _eventsRepository = eventsRepository,
        _mediaRepository = mediaRepository,
        super(const MediaState()) {
    on<MediaListenToGlobalSync>((event, emit) async {
      await emit.forEach(_globalSyncRepository.mediaStream,
          onData: (galleries) => state
              .copyWith(galleries..removeWhere((key, value) => value.isEmpty)));
    });

    on<MediaListenToEventSync>((event, emit) async {
      await emit.forEach(_eventsRepository.mediaStream, onData: (gallery) {
        if (gallery.value?.isEmpty ?? true) {
          return state.copyWith(Map<int, Map<int, Media>>.of(state.galleries)
            ..remove(gallery.key));
        } else {
          return state.copyWith(Map<int, Map<int, Media>>.of(state.galleries)
            ..update(
              gallery.key,
              (value) => gallery.value!,
              ifAbsent: () => gallery.value!,
            ));
        }
      });
    });

    on<MediaListenToNotifications>((event, emit) async {
      await emit.forEach(_mediaRepository.mediaStream,
          onData: (entry) => entry.value == null
              ? state.removeElement(entry.key)
              : state.addElement(entry.value!));
    });
  }

  @override
  MediaState fromJson(Map<String, dynamic> json) => MediaState(Map.of(json).map(
      (key, value) => MapEntry(int.parse(key), <int, Media>{
            for (var e in value.entries)
              int.parse(e.key): Media.fromJson(e.value)
          })));

  @override
  Map<String, dynamic> toJson(MediaState state) => (Map.of(state.galleries)
        ..removeWhere((key, value) => value.isEmpty))
      .map((key, value) => MapEntry(key.toString(),
          value.map((key, value) => MapEntry(key.toString(), value.toJson()))));

  final MediaRepository _mediaRepository;
  final EventsRepository _eventsRepository;
  final GlobalSyncRepository _globalSyncRepository;
}
