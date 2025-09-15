part of 'events_bloc.dart';

enum EventStatus {
  initial,
  loading,
  synchronized,
  syncFailed,
  updated,
  updateFailed,
  eventDeleted,
  groupDeleted,
  deleteFailed,
  addedToCalender,
  errorAddingToCalendar,
  calendarPermissionNotGranted,
  noCalendarFound
}

class EventsState extends Equatable {
  const EventsState(
      {this.events = const {},
      this.calendarIds = const {},
      this.syncing = const {},
      this.status = EventStatus.initial,
      this.synchronizedEventId});

  /// Map eventId -> event of all events the user has access to
  /// We might want to reduce it to make the app faster by using
  /// a separate local storage like Drift and only necessary events
  final Map<int, Event> events;

  /// Map eventId -> corresponding device calendar id for events that have been
  /// added to the device calendar.
  final Map<int, String> calendarIds;

  /// Ids of events that are currently being fetched from the backend to avoid double requests.
  final Set<int> syncing;

  /// Status serving as a signal for UI updates (loading indicators, snackbars...)
  final EventStatus status;

  /// id of the last event that was fetched.
  /// Used for confirmation when joining a linked event.
  final int? synchronizedEventId;

  @override
  List<Object?> get props =>
      [events, calendarIds, syncing, status, synchronizedEventId];

  EventsState copyWith(
          {Map<int, Event>? events,
          Map<int, String>? calendarIds,
          Set<int>? syncing,
          EventStatus? status,
          int? synchronizedEventId}) =>
      EventsState(
          events: events ?? this.events,
          calendarIds: calendarIds ?? this.calendarIds,
          syncing: syncing ?? this.syncing,
          status: status ?? this.status,
          synchronizedEventId: synchronizedEventId ?? this.synchronizedEventId);

  EventsState copyWithStatus(EventStatus status) =>
      copyWith(events: events, status: status);

  EventsState addToCalendarIds(int eventId, String calendarEventId) =>
      copyWith(calendarIds: Map.of(calendarIds)..[eventId] = calendarEventId);

  EventsState removeFromCalendarIds(int eventId) =>
      copyWith(calendarIds: Map.of(calendarIds)..remove(eventId));

  EventsState addToSyncing(int eventId) =>
      copyWith(syncing: Set.of(syncing)..add(eventId));

  EventsState removeFromSyncing(int eventId) =>
      copyWith(syncing: Set.of(syncing)..remove(eventId));

  List<Event> get groups => events.values.where((e) => e.isGroup).toList();

  List<Event> get pastEvents => events.values
      .where((event) => event.hasDate && !event.isGroup)
      .where((event) => (event.end ??
              event.start!.applyTime(const TimeOfDay(hour: 23, minute: 59)))
          .isBefore(DateTime.now()))
      .toList();

  // like futureEventsWithDate but includes events with no date
  List<Event> get allFutureEvents => events.values
      .where((event) =>
          !event.isGroup &&
          (!event.hasDate ||
              (event.end ??
                      event.start!
                          .applyTime(const TimeOfDay(hour: 23, minute: 59)))
                  .isAfter(DateTime.now())))
      .toList();

  // look at the end date for future + ongoing
  List<Event> get futureEventsWithDate => events.values
      .where((event) => event.hasDate && !event.isGroup)
      .where((event) => (event.end ??
              event.start!.applyTime(const TimeOfDay(hour: 23, minute: 59)))
          .isAfter(DateTime.now()))
      .toList();

  List<Event> get unscheduledEvents =>
      events.values.where((event) => !event.hasDate && !event.isGroup).toList();

  List<Event> get todayAndOngoingEvents => events.values
      .where((e) => !e.isGroup && e.start != null)
      .where((e) =>
          e.start!.isSameDate(DateTime.now()) ||
          (e.end != null &&
              e.start!.isBefore(DateTime.now()) &&
              e.end!.isAfter(DateTime.now())))
      .toList()
    ..sort(
      (a, b) => a.start!.compareTo(b.start!),
    );

  List<Event> getSoonEvents({Duration soonCutoff = const Duration(days: 14)}) =>
      events.values
          .where((event) =>
              !event.isGroup &&
              event.start != null &&
              !event.start!.isSameDate(DateTime.now()) &&
              event.start!.isAfter(DateTime.now()) &&
              event.start!.isBefore(DateTime.now().add(soonCutoff)))
          .toList()
        ..sort(
          (a, b) => a.start!.compareTo(b.start!),
        );

  bool isUnread(int eventId, DateTime? lastSeen, int currentUserId) {
    final event = events[eventId];
    if (event == null) {
      return false;
    } else {
      return event.isUnread(lastSeen, currentUserId);
    }
  }
}
