import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:app/events/events.dart';
import 'package:app/extensions.dart';
import 'package:app/general/general.dart';
import 'package:app/media/media.dart';
import 'package:app/users_events/users_events.dart';

part 'event_edit_state.dart';

class EventEditCubit extends Cubit<EventEditState> {
  EventEditCubit(
      {required int currentUserId,
      required EventsRepository eventsRepository,
      required MediaRepository mediaRepository,
      required bool isGroup,
      Event? event,
      Map<int, UserEvent> eventUsers = const {}})
      : _mediaRepository = mediaRepository,
        _eventsRepository = eventsRepository,
        super(EventEditInitial(
            currentUserId: currentUserId,
            event: event,
            isGroup: event?.isGroup ?? isGroup,
            eventUsers: eventUsers));

  void setTitle(String title) {
    emit(state.copyWith(title: title));
  }

  void setLocation(String? location) {
    emit(state.copyWith(location: Wrapped.value(location)));
  }

  void setDescription(String? description) {
    emit(state.copyWith(description: Wrapped.value(description)));
  }

  void setAllDay(bool value) {
    emit(state.copyWith(allDay: value));
  }

  void setDateRange(DateTimeRange dates) {
    emit(state.copyWith(
      start: Wrapped.value(dates.start),
      end: Wrapped.value(dates.end.isSameDate(dates.start) ? null : dates.end),
    ));
  }

  void setDate(DateTime? date, {required bool start}) {
    if (start) {
      if (date != null) {
        final time = state.start != null
            ? TimeOfDay.fromDateTime(state.start!)
            : const TimeOfDay(hour: 17, minute: 0);
        date = date.applyTime(time);
      }
      emit(state.copyWith(start: Wrapped.value(date)));
    } else {
      if (date != null) {
        final time = state.end != null
            ? TimeOfDay.fromDateTime(state.end!)
            : const TimeOfDay(hour: 17, minute: 0);
        date = date.applyTime(time);
      }
      emit(state.copyWith(end: Wrapped.value(date)));
    }
  }

  void setTime(TimeOfDay time, {required bool start}) {
    if (start) {
      if (state.start != null) {
        emit(
            state.copyWith(start: Wrapped.value(state.start!.applyTime(time))));
      }
    } else {
      if (state.end != null) {
        emit(state.copyWith(end: Wrapped.value(state.end!.applyTime(time))));
      } else if (state.start != null) {
        emit(state.copyWith(end: Wrapped.value(state.start!.applyTime(time))));
      }
    }
  }

  void setCoverImage(XFile? file) {
    emit(state.copyWith(
        coverImage: Wrapped.value(file),
        coverMediaId: const Wrapped.value(null)));
  }

  void setCentralized(bool centralized) {
    emit(state.copyWith(centralized: centralized));
  }

  void setUsers({Set<int>? organizersIds, Set<int>? invitedIds}) {
    emit(state.copyWith(
        organizersIds: organizersIds,
        invitedIds: invitedIds?.difference(organizersIds ?? {})));
  }

  void setGuestsCanInvite(bool value) {
    emit(state.copyWith(guestsCanInvite: value));
  }

  void create() async {
    emit(state.loading());
    final eventResult = await _eventsRepository.createEvent(
      isGroup: state.isGroup,
      centralized: state.centralized,
      guestsCanInvite: state.guestsCanInvite,
      title: state.title,
      description: state.description,
      location: state.location,
      allDay: state.allDay,
      start: state.start,
      end: state.allDay
          ? state.end?.applyTime(const TimeOfDay(hour: 23, minute: 59))
          : state.end,
      usersIds: state.invitedIds.toList(),
      organizersIds: state.organizersIds.toList(),
    );

    Event? event;
    eventResult.when(
        (returnedEvent) => event = returnedEvent, (error) => addError(error));
    if (event == null) {
      emit(state.copyWith(status: EventEditStatus.creationFailed));
      return;
    }
    if (state.coverImage == null) {
      // If no cover image has been defined, emit a success state and return
      emit(state.copyWith(
          id: event!.id,
          status: state.isGroup
              ? EventEditStatus.groupCreated
              : EventEditStatus.eventCreated));
    } else {
      await _setCoverFromFile(
          event: event!,
          successStatus: state.isGroup
              ? EventEditStatus.groupCreated
              : EventEditStatus.eventCreated,
          errorStatus: state.isGroup
              ? EventEditStatus.groupCreatedWithoutCover
              : EventEditStatus.eventCreatedWithoutCover);
    }
  }

  void update() async {
    emit(state.loading());
    final result = await _eventsRepository.editEvent(
      eventId: state.id!,
      title: state.title,
      description: state.description,
      location: state.location,
      allDay: state.allDay,
      start: state.start,
      end: state.allDay
          ? state.end?.applyTime(const TimeOfDay(hour: 23, minute: 59))
          : state.end,
      coverMediaId: state.coverMediaId,
      usersIds: state.invitedIds.toList(),
      organizersIds: state.organizersIds.toList(),
    );

    Event? event;
    result.when(
        (returnedEvent) => event = returnedEvent, (error) => addError(error));
    if (event == null) {
      emit(state.copyWith(status: EventEditStatus.updateFailed));
      return;
    }
    if (state.coverImage == null) {
      // If no cover image has been defined, emit a success state
      emit(state.copyWith(id: event!.id, status: EventEditStatus.updated));
      return;
    } else {
      await _setCoverFromFile(
          event: event!,
          successStatus: EventEditStatus.updated,
          errorStatus: EventEditStatus.updatedWithoutCover);
    }
  }

  Future<void> _setCoverFromFile(
      {required Event event,
      required EventEditStatus successStatus,
      required EventEditStatus errorStatus}) async {
    // If a cover image has been defined, upload it and save it errorDB, DB
    final record = await fileToMediaVersions(state.coverImage!);
    final mediaResult = await _mediaRepository.shareMedia(
        takenAt: record.takenAt,
        versions: record.versions,
        mediaType: record.mediaType,
        eventId: event.id,
        eventPublicId: event.publicId);

    Media? media;
    await mediaResult.when((returnedMedia) async => media = returnedMedia,
        (error) async => addError(error));
    if (media == null) {
      emit(state.copyWith(id: event.id, status: errorStatus));
      return;
    }

    // Finally, set the newly-created media as cover image of the new event
    final bool success =
        await _eventsRepository.setCoverImage(event.id, media!.id);
    if (success) {
      emit(state.copyWith(id: event.id, status: successStatus));
    } else {
      emit(state.copyWith(id: event.id, status: errorStatus));
    }
  }

  final EventsRepository _eventsRepository;
  final MediaRepository _mediaRepository;
}
