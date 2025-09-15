import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';

import 'package:app/chats/chats.dart';
import 'package:app/events/events.dart';
import 'package:app/extensions.dart';
import 'package:app/special_chat/special_chat.dart';
import 'package:app/users/users.dart';
import 'package:app/users_events/users_events.dart';
import 'package:app/utils.dart';

class ChatsList extends StatelessWidget {
  const ChatsList({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = context.read<UsersBloc>().userId!;
    return Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(AppLocalizations.of(context)!.chatsTab),
          actions: const [
            Padding(
                padding: EdgeInsets.only(right: 15), child: ProfilePageButton())
          ],
        ),
        body: Builder(builder: (context) {
          final lastMessages = context.select<ChatsBloc, List<ChatMessage>>(
              (bloc) => bloc.state.lastMessages);
          final userEvents =
              context.select<UsersEventsBloc, Map<int, UserEvent?>>(
                  (bloc) => bloc.state.userEvents);
          lastMessages
              .removeWhere((m) => userEvents[m.eventId]?.hideEvent ?? true);
          final lastSpecialMessage =
              context.select<SpecialChatBloc, ChatMessage?>(
                  (bloc) => bloc.state.messages.firstOrNull?.toChat(userId));
          final unreadSpecial = context
              .select<SpecialChatBloc, bool>((bloc) => bloc.state.unread > 0);
          if (lastSpecialMessage != null) {
            lastMessages.insert(0, lastSpecialMessage);
          }
          lastMessages.sort((a, b) => b.savedAt.compareTo(a.savedAt));
          return ListView.builder(
              itemCount: lastMessages.length,
              itemBuilder: (BuildContext context, int index) {
                final message = lastMessages[index];
                late final String title;
                late final bool unread;
                if (message.eventId != 0) {
                  // normal chat
                  title = context
                          .read<EventsBloc>()
                          .state
                          .events[message.eventId]
                          ?.title ??
                      AppLocalizations.of(context)!.unknown;
                  unread =
                      message.authorId != context.read<UsersBloc>().userId &&
                          (userEvents[message.eventId]
                                  ?.lastSeenChat
                                  ?.isBefore(message.savedAt) ??
                              true);
                } else {
                  // special chat
                  title = specialUser.firstname;
                  unread = unreadSpecial;
                }
                return ChatTile(
                    title: title, lastMessage: message, unread: unread);
              });
        }));
  }
}

class ChatTile extends StatelessWidget {
  const ChatTile(
      {super.key,
      required this.title,
      required this.lastMessage,
      required this.unread,
      this.leadingWidgetSize = 60});

  final String title;
  final ChatMessage lastMessage;
  final bool unread;
  final double leadingWidgetSize;

  @override
  Widget build(BuildContext context) {
    final author =
        context.read<UsersBloc>().state.getUserWithId(lastMessage.authorId);
    final theme = Theme.of(context);
    return ListTile(
        visualDensity: const VisualDensity(vertical: 2),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10),
        leading: SizedBox.square(
            dimension: leadingWidgetSize,
            child: EventLeadingWidget(
              eventId: lastMessage.eventId,
              radius: leadingWidgetSize / 2,
            )),
        title:
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Expanded(child: Text(title, overflow: TextOverflow.ellipsis)),
          Text(lastMessage.savedAt.toContextualString(context),
              style: Theme.of(context).textTheme.bodySmall)
        ]),
        subtitle: Text(
          lastMessage.authorId == 0
              ? lastMessage.text!
              : lastMessage.toNiceString(author?.firstname, context),
          softWrap: false,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        titleTextStyle: unread
            ? theme.textTheme.bodyLarge!.copyWith(fontWeight: FontWeight.bold)
            : null,
        subtitleTextStyle: unread
            ? theme.textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.bold)
            : theme.textTheme.bodyMedium!
                .copyWith(color: theme.colorScheme.onSurface.withOpacity(0.7)),
        onTap: () => lastMessage.eventId == 0
            ? context.go('/special-chat')
            : openEvent(context, lastMessage.eventId, initialTabIndex: 1));
  }
}
