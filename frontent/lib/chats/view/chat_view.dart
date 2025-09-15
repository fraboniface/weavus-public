import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:intl/intl.dart';
import 'package:scroll_to_index/scroll_to_index.dart';

import 'package:app/chats/chats.dart';
import 'package:app/extensions.dart';
import 'package:app/users/users.dart';

class ChatView extends StatefulWidget {
  ChatView(
      {super.key,
      required this.messages,
      required this.inputWidget,
      this.maxIntervalToDisplayTime = const Duration(minutes: 15)});
  final List<ChatMessage> messages;
  final Widget inputWidget;
  final Duration maxIntervalToDisplayTime;
  final List<MessagesSequence> _elements = [];

  @override
  State<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<ChatView> {
  final _scrollController = AutoScrollController();

  @override
  void dispose() {
    super.dispose();
    _scrollController.dispose();
  }

  void displayNewMessages() {
    for (ChatMessage m in widget.messages) {
      addMessage(m);
    }
  }

  @override
  Widget build(BuildContext context) {
    displayNewMessages();

    return BlocListener<ChatsBloc, ChatsState>(
        listenWhen: (previous, current) => previous.status != current.status,
        listener: (context, state) {
          if (state.status == MessageStatus.sent) {
            _scrollController.animateTo(
              0,
              duration: const Duration(milliseconds: 300),
              curve: Curves.linearToEaseOut,
            );
          }
        },
        child: Scaffold(
            body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Column(
            children: [
              Expanded(
                  child: widget._elements.isEmpty
                      ? Padding(
                          padding: EdgeInsets.zero,
                          child: Center(
                            child: Text(
                              AppLocalizations.of(context)!.chatPlaceholder,
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                          ))
                      : ListView.builder(
                          controller: _scrollController,
                          reverse: true,
                          itemCount: widget._elements.length,
                          itemBuilder: (context, index) =>
                              widget._elements[index])),
              BlocSelector<ChatsBloc, ChatsState, MessageStatus>(
                  selector: (state) => state.status,
                  builder: (context, status) => (status ==
                          MessageStatus.pending)
                      ? Align(
                          alignment: Alignment.bottomRight,
                          child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: CircularProgressIndicator(
                                  color:
                                      Theme.of(context).colorScheme.secondary)))
                      : const SizedBox.shrink()),
              widget.inputWidget,
            ],
          ),
        )));
  }

  void addMessage(ChatMessage message) {
    User? author =
        context.read<UsersBloc>().state.getUserWithId(message.authorId);
    if (author == null) return;

    bool authorIsUser = author.id == context.read<UsersBloc>().userId;
    bool displayTime = true;
    bool sameAuthor = false;

    //If List is not empty then get last message
    MessagesSequence lastElement;
    if (widget._elements.isNotEmpty) {
      lastElement = widget._elements.last;

      //Check if we need to add the time
      displayTime = lastElement.messages.last.timeDiff(message) >
          widget.maxIntervalToDisplayTime;

      sameAuthor = message.sameAuthor(lastElement.messages.last);

      if (displayTime) {
        widget._elements.add(MessagesSequence(
          msg: message,
          controller: _scrollController,
          author: author,
          authorIsUser: authorIsUser,
        ));
      } else {
        if (sameAuthor) {
          lastElement.addMessage(message);
        } else {
          lastElement.showTimeInfo = false;
          widget._elements.add(MessagesSequence(
            msg: message,
            controller: _scrollController,
            author: author,
            authorIsUser: authorIsUser,
          ));
        }
      }
    } else {
      ///first message
      widget._elements.add(MessagesSequence(
        msg: message,
        controller: _scrollController,
        author: author,
        authorIsUser: authorIsUser,
      ));
    }
  }
}

class MessagesSequence extends StatelessWidget {
  MessagesSequence(
      {super.key,
      required ChatMessage msg,
      required this.author,
      required this.controller,
      required this.authorIsUser,
      this.showTimeInfo = true}) {
    messages.add(msg);
  }

  final User author;
  final AutoScrollController controller;
  List<ChatMessage> messages = [];
  bool authorIsUser = false;
  bool showTimeInfo;

  void addMessage(ChatMessage msg) {
    messages.add(msg);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);
    List<Widget> list = [
      Padding(
          padding: theme.paddingChatBlock,
          child: authorIsUser
              ? const SizedBox(height: 8)
              : Text(
                  author.firstname,
                  style: TextStyle(
                    fontSize: theme.authorFontSize,
                    fontWeight: FontWeight.bold,
                  ),
                ))
    ];

    ChatMessage msg;
    for (int i = 0; i < messages.length; i++) {
      msg = messages[i];
      list.insert(
          1,
          AutoScrollTag(
              key: ValueKey(msg.id),
              controller: controller,
              index: msg.id,
              highlightColor: Colors.black,
              child: MessageWithRepliedAndReactions(
                  message: msg,
                  controller: controller,
                  isFirst: (i == messages.length - 1),
                  isLast: (i == 0))));
    }

    return Padding(
        padding: theme.paddingChatBlock,
        child: Column(
            crossAxisAlignment: authorIsUser
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              showTimeInfo
                  ? Center(
                      child: Text(
                      getTimeString(context),
                      style: TextStyle(
                        color: theme.timeInfoColor,
                        fontSize: theme.timeInfoFontsize,
                      ),
                    ))
                  : const SizedBox.shrink(),
              Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    authorIsUser
                        ? const SizedBox.shrink()
                        : Align(
                            alignment: Alignment.bottomLeft,
                            child: Padding(
                              padding: theme.paddingAvatar,
                              child: ContactDetails(
                                  userId: author.id,
                                  child: UserAvatar(author.id,
                                      radius: theme.avatarRadius)),
                            )),
                    Expanded(
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: authorIsUser
                                ? CrossAxisAlignment.end
                                : CrossAxisAlignment.start,
                            children: list))
                  ])
            ]));
  }

  String getTimeString(BuildContext context) {
    final now = DateTime.now();
    final sent = messages.last.savedAt.toLocal();
    final locale = Localizations.localeOf(context).toString();
    late final DateFormat format;
    bool addYesterday = false;
    if (sent.isSameDate(now)) {
      format = DateFormat.Hm(locale);
    } else if (sent.isSameDate(now.subtract(const Duration(days: 1)))) {
      addYesterday = true;
      format = DateFormat.Hm(locale);
    } else if (sent.year == now.year) {
      format = DateFormat.MMMd(locale).add_Hm();
    } else {
      format = DateFormat.yMMMd(locale).add_Hm();
    }
    final text = addYesterday
        ? '${AppLocalizations.of(context)!.yesterday} ${format.format(sent)}'
        : format.format(sent);
    return text;
  }
}
