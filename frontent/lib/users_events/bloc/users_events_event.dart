part of 'users_events_bloc.dart';

sealed class UsersEventsEvent extends Equatable {
  const UsersEventsEvent();

  @override
  List<Object?> get props => [];
}

/// Starts listener to global pull to update [state.usersEvents]
final class UsersEventsListenToGlobalSync extends UsersEventsEvent {}

/// Starts listener to global pull to update [state.userId]
final class UsersEventsListenToUserSet extends UsersEventsEvent {}

/// Starts listener to event pull to update or delete the [UserEvent] objects
/// corresponding to that specific event.
final class UsersEventsListenToEventSync extends UsersEventsEvent {}

/// If [otherUserId] is null, sends a reply [coming] of the current user to event [eventId].
/// Otherwise, sends a reply [coming] of the user [otherUserId] to event [eventId].
/// This second case will work only if the current user is admin of the event.
final class SetReply extends UsersEventsEvent {
  final int eventId;
  final bool? coming;
  final int? otherUserId;
  const SetReply(
      {required this.eventId, required this.coming, this.otherUserId});

  @override
  List<Object?> get props => [eventId, coming, otherUserId];
}

/// Add the [UserEvent] object corresponding to a newly joined event.
/// See [JoinEventCubit].
final class UserEventAdded extends UsersEventsEvent {
  final UserEvent ue;
  const UserEventAdded(this.ue);

  @override
  List<Object> get props => [ue];
}

/// Asks the backend to delete the UserEvent object and locally deletes the event.
final class QuitEventRequested extends UsersEventsEvent {
  final int eventId;
  final bool isGroup;
  const QuitEventRequested({required this.eventId, required this.isGroup});

  @override
  List<Object> get props => [eventId];
}

/// Mark event [eventId] as read.
final class EventRead extends UsersEventsEvent {
  final int eventId;
  final bool tellBackend;
  const EventRead(this.eventId, {this.tellBackend = true});

  @override
  List<Object> get props => [eventId];
}

/// Mark all messages in the chat of event [eventId] as read.
final class ChatRead extends UsersEventsEvent {
  final int eventId;
  final bool tellBackend;
  const ChatRead(this.eventId, {this.tellBackend = true});

  @override
  List<Object> get props => [eventId];
}

/// Mark all media in the gallery of event [eventId] as seen.
final class GallerySeen extends UsersEventsEvent {
  final int eventId;
  final bool tellBackend;
  const GallerySeen(this.eventId, {this.tellBackend = true});

  @override
  List<Object> get props => [eventId];
}

/// Set admin rights of user [userId] on event [eventId] to [admin].
final class SetAdmin extends UsersEventsEvent {
  final int eventId;
  final int userId;
  final bool admin;
  const SetAdmin(
      {required this.eventId, required this.userId, required this.admin});

  @override
  List<Object> get props => [eventId, userId];
}

/// Toggle notifications for event [eventId] and the current user.
final class ToggleNotifications extends UsersEventsEvent {
  final int eventId;
  const ToggleNotifications(this.eventId);

  @override
  List<Object> get props => [eventId];
}

/// Toggle hidden state for event [eventId] and the current user.
final class ToggleHidden extends UsersEventsEvent {
  final int eventId;
  const ToggleHidden(this.eventId);

  @override
  List<Object> get props => [eventId];
}
