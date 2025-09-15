import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'package:app/chats/chats.dart';
import 'package:app/general/wrappers.dart';
import 'package:app/users_events/bloc/users_events_bloc.dart';
import 'package:app/utils.dart';

/// Widget representing a chat page/tab of event [eventId].
class EventChat extends StatelessWidget {
  const EventChat({super.key, required this.eventId});
  final int eventId;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final localization = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);

    final Iterable<int>? userIds =
        context.read<UsersEventsBloc>().state.usersEvents[eventId]?.keys;
    if (userIds == null) return const SizedBox.shrink();
    final List<String> userNames =
        userIds.map((userId) => getUserName(context, userId)).toList();
    return BlocListener<ChatsBloc, ChatsState>(
        listenWhen: (previous, current) => previous.status != current.status,
        listener: (context, state) {
          switch (state.status) {
            case MessageStatus.sendFailed:
              showErrorSnackBar(
                  localization.messageTransmissionError, messenger, colors);
              break;
            case MessageStatus.mediaUploadFailed:
              showErrorSnackBar(localization.uploadFailed, messenger, colors);
              break;
            case MessageStatus.invalidFileType:
              showErrorSnackBar(
                  localization.mediaInvalidFileType, messenger, colors);
              break;
            default:
          }
        },
        child: BlocSelector<ChatsBloc, ChatsState, List<ChatMessage>?>(
            selector: (state) => state.chats[eventId],
            builder: (context, messages) => ChatTheme(
                theme: Theme.of(context),
                child: UserTagLinkifierHolder(
                    names: userNames,
                    child: ChatView(
                      messages: messages ?? [],
                      inputWidget: ColorSwap(
                          child: CustomMessageInput(eventId: eventId)),
                    )))));
  }
}
