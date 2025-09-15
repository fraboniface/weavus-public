import 'package:flutter/material.dart';
import 'package:equatable/equatable.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';

import 'package:app/events/events.dart';
import 'package:app/extensions.dart';
import 'package:app/general/general.dart';

part 'events_state.dart';
part 'events_event.dart';

class EventsBloc extends HydratedBloc<EventsEvent, EventsState> {
  EventsBloc(
      {required EventsRepository eventsRepository,
      required GlobalSyncRepository globalSyncRepository})
      : _globalSyncRepository = globalSyncRepository,
        _eventsRepository = eventsRepository,
        super(const EventsState()) {
    on<EventsListenToGlobalSync>((blocEvent, emit) async {
      await emit.forEach(_globalSyncRepository.eventsStream,
          onData: (newEvents) {
        CalendarRepository.syncCalendarEvents(newEvents.values).then(
            (calendarIds) => emit(state.copyWith(calendarIds: calendarIds)));
        return state.copyWith(events: newEvents);
      });
    });

    on<EventsListenToNotifications>((blocEvent, emit) async {
      await emit.forEach(_eventsRepository.eventsStream, onData: (record) {
        if (record.event == null &&
            record.coverMediaId == null &&
            record.currency == null) {
          // event was deleted
          if (state.calendarIds.containsKey(record.eventId)) {
            CalendarRepository.deleteEventFromCalendar(
                state.calendarIds[record.eventId]!);
          }
          final isGroup = state.events[record.eventId]?.isGroup ?? false;
          return state.copyWith(
              events: Map.of(state.events)..remove(record.eventId),
              calendarIds: Map.of(state.calendarIds)..remove(record.eventId),
              status: record.preventDeleteMessage
                  ? null
                  : isGroup
                      ? EventStatus.groupDeleted
                      : EventStatus.eventDeleted);
        } else if (record.event == null && record.coverMediaId != null) {
          // event cover was changed
          return state.copyWith(
              events: Map.of(state.events)
                ..update(
                    record.eventId,
                    (e) => e.copyWith(
                        coverMediaId: Wrapped.value(record.coverMediaId))));
        } else if (record.event == null && record.currency != null) {
          // event currency was changed
          return state.copyWith(
              events: Map.of(state.events)
                ..update(record.eventId,
                    (e) => e.copyWith(currency: record.currency)));
        } else {
          // event was modified
          if (state.calendarIds.containsKey(record.eventId)) {
            CalendarRepository.updateCalendarEvent(
                record.event!, state.calendarIds[record.eventId]!);
          }
          return state.copyWith(
              events: Map.of(state.events)..[record.eventId] = record.event!);
        }
      });
    });

    on<SyncEvent>((blocEvent, emit) async {
      if (state.syncing.contains(blocEvent.eventId)) return;
      emit(state.addToSyncing(blocEvent.eventId));
      final result = await _eventsRepository.getEvent(blocEvent.eventId);
      await result.when((Event event) async {
        emit(state.copyWith(
            status: EventStatus.synchronized, synchronizedEventId: event.id));
      }, (error) async {
        addError(error);
        emit(state.copyWithStatus(EventStatus.syncFailed));
      });
      emit(state.removeFromSyncing(blocEvent.eventId));
    });

    on<DeleteEvent>((blocEvent, emit) async {
      _eventsRepository.deleteEvent(blocEvent.eventId);
    });

    on<RemoveEvent>((blocEvent, emit) async {
      _eventsRepository.removeEvent(blocEvent.eventId);
    });

    on<SetCoverImage>((blocEvent, emit) async {
      final success = await _eventsRepository.setCoverImage(
          blocEvent.eventId, blocEvent.mediaId);
      if (success) {
        emit(state.copyWithStatus(EventStatus.updated));
      } else {
        emit(state.copyWithStatus(EventStatus.updateFailed));
      }
    });

    on<SetCurrency>((blocEvent, emit) async {
      final success = await _eventsRepository.setCurrency(
          blocEvent.eventId, blocEvent.currency);
      if (success) {
        emit(state.copyWithStatus(EventStatus.updated));
      } else {
        emit(state.copyWithStatus(EventStatus.updateFailed));
      }
    });

    on<PatchEventSettings>((blocEvent, emit) async {
      final result = await _eventsRepository.patchEventSettings(
        eventId: blocEvent.eventId,
        centralized: blocEvent.centralized,
        guestsCanInvite: blocEvent.guestsCanInvite,
        guestsCanSeeGuests: blocEvent.guestsCanSeeGuests,
        guestsCanSendMessages: blocEvent.guestsCanSendMessages,
      );
      await result.when((success) {
        emit(state.copyWith(
            events: Map.of(state.events)
              ..update(
                  blocEvent.eventId,
                  (e) => e.copyWith(
                        centralized: blocEvent.centralized,
                        guestsCanInvite: blocEvent.guestsCanInvite,
                        guestsCanSeeGuests: blocEvent.guestsCanSeeGuests,
                        guestsCanSendMessages: blocEvent.guestsCanSendMessages,
                      ))));
      }, (error) async {
        addError(error);
        emit(state.copyWithStatus(EventStatus.updateFailed));
      });
    });

    on<EditUsers>((blocEvent, emit) async {
      emit(state.copyWithStatus(EventStatus.loading));
      final event = state.events[blocEvent.eventId];
      if (event == null) return;
      final result = await _eventsRepository.editEvent(
        eventId: event.id,
        title: event.title,
        description: event.description,
        location: event.location,
        allDay: event.allDay,
        start: event.start,
        end: event.end,
        coverMediaId: event.coverMediaId,
        usersIds: blocEvent.usersIds.toList(),
      );

      if (result.isSuccess()) {
        emit(state.copyWithStatus(EventStatus.updated));
      } else {
        emit(state.copyWithStatus(EventStatus.updateFailed));
      }
    });

    on<AddToCalendar>((blocEvent, emit) async {
      final event = state.events[blocEvent.eventId];
      if (event == null || !event.hasDate) return;
      final result = await CalendarRepository.addEventToCalendar(event);
      result.when(
          (String calendarId) => emit(state
              .addToCalendarIds(blocEvent.eventId, calendarId)
              .copyWithStatus(EventStatus.addedToCalender)),
          (EventStatus errorStatus) {
        emit(state.copyWithStatus(errorStatus));
      });
    });
  }

  // only EventModel as a fromJson and a toJson method
  @override
  EventsState fromJson(Map<String, dynamic> json) => EventsState(
      events: Map.of(json['events']).map(
          (key, value) => MapEntry(int.parse(key), EventModel.fromJson(value))),
      calendarIds: Map.of(json['calendarIds'])
          .map((key, value) => MapEntry(int.parse(key), value)));

  @override
  Map<String, dynamic> toJson(EventsState state) => {
        'events': state.events
            .map((key, value) => MapEntry(key.toString(), value.toJson())),
        'calendarIds': state.calendarIds
            .map((key, value) => MapEntry(key.toString(), value)),
      };

  final EventsRepository _eventsRepository;
  final GlobalSyncRepository _globalSyncRepository;
}
