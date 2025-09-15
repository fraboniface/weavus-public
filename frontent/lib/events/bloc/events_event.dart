part of 'events_bloc.dart';

sealed class EventsEvent extends Equatable {
  const EventsEvent();

  @override
  List<Object?> get props => [];
}

/// Starts the listener that fills the state with data coming
/// from the backend, whenever a global pull is requested.
final class EventsListenToGlobalSync extends EventsEvent {}

/// Starts the listener that reacts to incoming notifications from
/// the backend, e.g. updated or cancelled events.
final class EventsListenToNotifications extends EventsEvent {}

/// Fetches an event from the backend.
final class SyncEvent extends EventsEvent {
  final int eventId;
  const SyncEvent(this.eventId);

  @override
  List<Object> get props => [eventId];
}

/// Asks the backend to delete event [eventId] along with all of its associated data
/// (messages, expenses, media, polls, ...).
final class DeleteEvent extends EventsEvent {
  final int eventId;
  const DeleteEvent(this.eventId);

  @override
  List<Object> get props => [eventId];
}

/// Removes an event from all blocs without doing anything in the backend.
/// Used when the user declines a linked event.
final class RemoveEvent extends EventsEvent {
  final int eventId;
  const RemoveEvent(this.eventId);

  @override
  List<Object> get props => [eventId];
}

/// Asks the backend to set the media with id [mediaId] as the cover image
/// of event [eventId]. If [mediaId] is null, removes the cover without
/// deleting the corresponding media object.
final class SetCoverImage extends EventsEvent {
  final int eventId;
  final int? mediaId;
  const SetCoverImage(this.eventId, this.mediaId);

  @override
  List<Object?> get props => [eventId, mediaId];
}

/// Sets the event's default currency
final class SetCurrency extends EventsEvent {
  final int eventId;
  final String currency;
  const SetCurrency(this.eventId, this.currency);

  @override
  List<Object?> get props => [eventId, currency];
}

/// Sets the event settings to the non-null values defined here
final class PatchEventSettings extends EventsEvent {
  final int eventId;
  final bool? centralized;
  final bool? guestsCanInvite;
  final bool? guestsCanSeeGuests;
  final bool? guestsCanSendMessages;
  const PatchEventSettings({
    required this.eventId,
    this.centralized,
    this.guestsCanInvite,
    this.guestsCanSeeGuests,
    this.guestsCanSendMessages,
  });

  @override
  List<Object?> get props => [
        eventId,
        centralized,
        guestsCanInvite,
        guestsCanSeeGuests,
        guestsCanSendMessages,
      ];
}

/// Add event to device calendar.
final class AddToCalendar extends EventsEvent {
  final int eventId;
  const AddToCalendar(this.eventId);

  @override
  List<Object?> get props => [eventId];
}

/// Add or remove users
///
/// Every user not in [usersIds] will not be part of the event at all,
/// even if he's an organizer, to the exception of the current user.
///
/// New users have isOrganizer false;
/// isOrganizer is left unchanged for remaining users.
final class EditUsers extends EventsEvent {
  final int eventId;
  final Set<int> usersIds;
  const EditUsers({required this.eventId, required this.usersIds});

  @override
  List<Object?> get props => [usersIds];
}
