import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'package:app/chats/chats.dart';
import 'package:app/users/users.dart';
import 'package:app/utils.dart';

class MessageReactionsBubble extends StatelessWidget {
  const MessageReactionsBubble({super.key, required this.message});
  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);
    Map<String, int> groupedEmoji = {};
    message.reactions.forEach((key, value) {
      if (groupedEmoji.containsKey(value)) {
        groupedEmoji[value] = groupedEmoji[value]! + 1;
      } else {
        groupedEmoji[value] = 1;
      }
    });
    List<Widget> list = [];
    groupedEmoji.forEach((key, value) {
      list.add(Padding(
        padding: const EdgeInsets.all(1.0),
        child: value != 1
            ? Text("$key$value",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: theme.reactionFontSize))
            : Text(
                key,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: theme.reactionFontSize),
              ),
      ));
    });

    return GestureDetector(
      onTap: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          builder: (BuildContext context) =>
              MessageReactionsList(reactions: message.reactions)),
      child: Container(
        margin: const EdgeInsets.all(2.0),
        padding: const EdgeInsets.all(4.0),
        decoration: BoxDecoration(
            color: theme.boxColor,
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(color: Theme.of(context).colorScheme.surface)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: list,
        ),
      ),
    );
  }
}

class MessageReactionsList extends StatelessWidget {
  const MessageReactionsList({super.key, required this.reactions});
  final Map<int, String> reactions;

  @override
  Widget build(BuildContext context) {
    final topWidget = ListTile(
      titleTextStyle: Theme.of(context).textTheme.titleMedium,
      title: Text(AppLocalizations.of(context)!
          .reactionsBottomSheetTitle(reactions.length)),
    );
    List<Widget> list = [topWidget];
    reactions.forEach((userId, emoji) {
      list.add(ListTile(
        visualDensity: const VisualDensity(vertical: -2),
        leading: UserAvatar(userId),
        title: Text(getUserName(context, userId)),
        trailing: Text(
          emoji,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ));
    });
    return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.3,
        maxChildSize: 0.3,
        builder: (context, scrollController) =>
            ListView(controller: scrollController, children: list));
  }
}

class EmojiReactionRow extends StatelessWidget {
  const EmojiReactionRow(
      {super.key, required this.onTap, required this.message});
  final void Function(String?) onTap;
  final ChatMessage message;
  final List<String> emojis = const ['👍', '👎', '❤️', '😂', '😢', '😮'];

  @override
  Widget build(BuildContext context) {
    final user = context.read<UsersBloc>().state.currentUser;
    if (user == null) return Container();
    return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: emojis
            .map((e) => EmojiReactionWidget(
                emoji: e,
                onTap: onTap,
                selected: message.reactions.containsKey(user.id) &&
                    message.reactions[user.id] == e))
            .toList());
  }
}

class EmojiReactionWidget extends StatelessWidget {
  final String emoji;
  final void Function(String?) onTap;
  final bool selected;

  const EmojiReactionWidget(
      {super.key,
      required this.emoji,
      required this.onTap,
      required this.selected});

  @override
  Widget build(BuildContext context) {
    return Container(
        decoration: selected
            ? BoxDecoration(
                color: ChatTheme.of(context).authorBoxColor,
                borderRadius: BorderRadius.circular(10.0),
              )
            : null,
        child: GestureDetector(
            onTap: () => onTap(selected ? null : emoji),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                emoji,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            )));
  }
}
