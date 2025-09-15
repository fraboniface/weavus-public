part of 'users_events_bloc.dart';

enum UserEventStatus {
  initial,
  replied,
  replyFailed,
  joined,
  joinFailed,
  eventQuit,
  groupQuit,
  failedToQuit,
  adminChanged,
  adminChangeFailed,
  error
}

class UsersEventsState extends Equatable {
  const UsersEventsState(
      {this.userId,
      this.usersEvents = const {},
      this.status = UserEventStatus.initial});

  /// Id of the current user. Null if not set.
  final int? userId;

  /// Structure containing [UserEvent] objects for all events and contacts of
  /// the current user, where contacts include him-or-herself.
  /// It is organised as Map<eventId, Map<contactId, [UserEvent]>>,
  /// where contactId is the user id of a given contact.
  final Map<int, Map<int, UserEvent>> usersEvents;

  /// Status emitted by the last operation.
  /// Used mainly to alert the user when an error occurs.
  final UserEventStatus status;

  /// Map containing the [UserEvent] object of the current user for each event.
  Map<int, UserEvent> get userEvents {
    final Map<int, UserEvent> res = {};
    for (var e in usersEvents.entries) {
      if (e.value.containsKey(userId)) {
        res.addEntries({MapEntry(e.key, e.value[userId]!)});
      }
    }
    return res;
  }

  @override
  List<Object?> get props => [userId, usersEvents, status];

  UsersEventsState copyWith(
          {int? userId,
          Map<int, Map<int, UserEvent>>? usersEvents,
          UserEventStatus? status}) =>
      UsersEventsState(
          userId: userId ?? this.userId,
          usersEvents: usersEvents ?? this.usersEvents,
          status: status ?? this.status);

  UsersEventsState setUserId(int? userId) => copyWith(userId: userId);

  UsersEventsState copyWithElement(UserEvent ue, {UserEventStatus? status}) {
    return copyWith(
        usersEvents: Map<int, Map<int, UserEvent>>.of(usersEvents)
          ..update(
              ue.eventId,
              (value) => Map<int, UserEvent>.of(value)
                ..update(ue.userId, (value) => ue, ifAbsent: () => ue),
              ifAbsent: () => {ue.userId: ue}),
        status: status);
  }

  UsersEventsState copyWithStatus(UserEventStatus newStatus) =>
      copyWith(usersEvents: usersEvents, status: newStatus);

  /// Returns the [UserEvent] object linking event [eventId] and:
  /// - the user with id [contactId] if non-null;
  /// - the current user otherwise.
  /// Returns null if not found.
  UserEvent? get(int? eventId, {int? contactId}) =>
      usersEvents[eventId]?[contactId ?? userId];

  /// Whether user [contactId] (if non-null) or the current user (otherwise)
  /// is an admin of event [eventId].
  bool isOrganizer(int? eventId, {int? contactId}) =>
      get(eventId, contactId: contactId)?.isOrganizer ?? false;

  /// Returns the ids of the organizers/admins of event [eventId].
  List<int> organizers(int eventId) {
    if (!usersEvents.containsKey(eventId)) return [];
    return usersEvents[eventId]!
        .values
        .where((ue) => ue.isOrganizer)
        .map((e) => e.userId)
        .toList();
  }

  /// Returns the ids of confirmed participants to event [eventId].
  /// This includes organizers/admins and invited with [invitationReply] = true.
  List<int> allParticipants(int eventId) {
    if (!usersEvents.containsKey(eventId)) return [];
    return usersEvents[eventId]!
        .values
        .where((ue) =>
            ue.participation == ParticipationStatus.yes || ue.isOrganizer)
        .map((e) => e.userId)
        .toList();
  }

  /// Returns the ids of users invited to event [eventId] whose [UserEvent]
  /// object has [invitationReply]==[reply].
  List<int> invitedWithAnswer(int eventId, ParticipationStatus reply) {
    if (!usersEvents.containsKey(eventId)) return [];
    return usersEvents[eventId]!
        .values
        .where((ue) => !ue.isOrganizer && ue.participation == reply)
        .map((e) => e.userId)
        .toList();
  }
}

final class UsersEventsInitial extends UsersEventsState {}
