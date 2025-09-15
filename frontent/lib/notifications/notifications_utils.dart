import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:app/chats/chats.dart';
import 'package:app/events/events.dart';
import 'package:app/main.dart';
import 'package:app/media/media.dart';
import 'package:app/polls/polls.dart';
import 'package:app/special_chat/special_chat.dart';

import 'notification_enum.dart';

NotificationAction? getAction(String action) => NotificationAction.values
    .where((a) => a.backendRepresentation == action)
    .firstOrNull;

/// Parses a Map<String, String> to a Map<String, dynamic> with values casted to their
/// "real" type.
///
/// Recursively casts nested objects as well.
///
/// Case insensitive for booleans.
Map<String, dynamic> parseNotificationPayload(Map<dynamic, dynamic> data) {
  var copy = Map<String, dynamic>.from(data);
  for (var entry in copy.entries) {
    var a = entry.value;
    try {
      if (a is String) {
        a = bool.tryParse(a, caseSensitive: false) ?? a;
        if (a is String) {
          a = jsonDecode(a.replaceAll("'", "\""));
          if (a is Map) {
            a = parseNotificationPayload(a);
          }
        }
      }
      copy[entry.key] = a;
    } on FormatException {
      continue;
    }
  }
  return copy;
}

({NotificationAction action, int? eventId, bool showOverlay})?
    ingestNotificationData(Map<String, dynamic> data) {
  if (!data.containsKey('action')) return null;

  NotificationAction? action = getAction(data['action']!);
  if (action == null) return null;

  int? eventId = data['event_id'];

  final BuildContext? context = navigatorKey.currentContext;
  if (context == null) return null;

  final eventsRepository = context.read<EventsRepository>();
  final chatsRepository = context.read<ChatsRepository>();
  final mediaRepository = context.read<MediaRepository>();
  final pollsRepository = context.read<PollsRepository>();
  final specialChatRepository = context.read<SpecialChatRepository>();

  bool showOverlay = false;
  switch (action) {
    case NotificationAction.newEvent ||
          NotificationAction.eventUpdated ||
          NotificationAction.evenTitleModified ||
          NotificationAction.eventDatesModified ||
          NotificationAction.eventLocationModified ||
          NotificationAction.groupCreated ||
          NotificationAction.groupRenamed:
      eventsRepository.getEvent(eventId!);
      showOverlay = true;
      break;

    case NotificationAction.eventDeleted:
      eventsRepository.removeEvent(eventId!);
      showOverlay = true;
      break;

    case NotificationAction.newMessage:
      data['message_type'] = data['message_type_app'];
      chatsRepository.receiveChatMessage(data);
      showOverlay = true;
      break;

    case NotificationAction.messageModified:
      chatsRepository.propagateMessageEdit(
          data['message_id'], eventId!, data['text']);
      showOverlay = false;
      break;

    case NotificationAction.messageDeleted:
      chatsRepository.propagateMessageEdit(data['message_id'], eventId!);
      showOverlay = false;
      break;

    case NotificationAction.newReaction:
      chatsRepository.propagateMessageReaction(
          eventId: eventId!,
          userId: data['user_id'],
          messageId: data['message_id'],
          emoji: data['emoji']);
      showOverlay = false;
      break;

    case NotificationAction.reactionDeleted:
      chatsRepository.propagateMessageReaction(
          eventId: eventId!,
          userId: data['user_id'],
          messageId: data['message_id'],
          emoji: null);
      showOverlay = false;
      break;

    case NotificationAction.newMedia:
      mediaRepository.receiveMedia(data['media_ids']);
      showOverlay = true;
      break;

    case NotificationAction.pollCreated ||
          NotificationAction.pollPatched ||
          NotificationAction.pollOptionCreated ||
          NotificationAction.pollOptionEdited:
      pollsRepository.getPoll(data['poll_id']);
      showOverlay = action == NotificationAction.pollCreated;
      break;

    case NotificationAction.pollDeleted:
      pollsRepository.streamPoll(eventId!, data['poll_id'], null);
      showOverlay = true;
      break;

    case NotificationAction.pollOptionPatched:
      pollsRepository.streamOption(
          eventId!, data['poll_id'], data['option_id'], null,
          status: PollOptionStatus.values.byName(data['status']));
      showOverlay = false;
      break;

    case NotificationAction.pollOptionDeleted:
      pollsRepository.streamOption(
          eventId!, data['poll_id'], data['option_id'], null);
      showOverlay = false;
      break;

    case NotificationAction.pollVoteCreated ||
          NotificationAction.pollVoteCreated:
      pollsRepository.streamVote(eventId!, data['poll_id'], data['option_id'],
          data['user_id'], data['quantity']);
      showOverlay = false;
      break;

    case NotificationAction.pollVoteDeleted:
      pollsRepository.streamVote(
          eventId!, data['poll_id'], data['option_id'], data['user_id'], 0);
      showOverlay = false;
      break;

    case NotificationAction.specialMessage:
      eventId = 0;
      specialChatRepository.receiveMessage(data);
      showOverlay = false;
      break;

    default:
      return null;
  }

  return (action: action, eventId: eventId, showOverlay: showOverlay);
}
