/// Action that triggered the notification.
enum NotificationAction {
  newEvent('event_created', 0),
  eventUpdated('event_updated', 0),
  eventCancelled,
  eventDeleted('event_deleted', 0),
  evenTitleModified("event_title_modified", 0),
  eventDatesModified("event_dates_modified", 0),
  eventLocationModified("event_location_modified", 0),
  groupCreated("group_created", 0),
  groupRenamed("group_renamed", 0),
  newMessage('new_message', 1),
  messageModified('message_modified', 1),
  messageDeleted('message_deleted', 1),
  newMedia('new_media', 4),
  mediaDeleted,
  newReaction('message_reaction_added', 1),
  reactionDeleted('message_reaction_deleted', 1),
  specialMessage('special_message'),
  pollCreated('poll_created', 2),
  pollPatched('poll_patched', 2),
  pollDeleted('poll_deleted', 2),
  pollOptionCreated('poll_option_created', 2),
  pollOptionEdited('poll_option_edited', 2),
  pollOptionPatched('poll_option_patched', 2),
  pollOptionDeleted('poll_option_deleted', 2),
  pollVoteCreated('poll_vote_created', 2),
  pollVoteEdited('poll_vote_edited', 2),
  pollVoteDeleted('poll_vote_deleted', 2);

  const NotificationAction([this.backendRepresentation, this.tabIndex = 0]);

  /// Normalized string identifying what triggered the notification.
  /// Used to determine how to process the payload.
  final String? backendRepresentation;

  /// Index of the tab in EventScreen that we want to open when the user
  /// taps on the notification.
  final int tabIndex;
}
