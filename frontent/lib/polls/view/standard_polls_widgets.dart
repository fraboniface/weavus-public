import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'package:app/general/general.dart';
import 'package:app/polls/polls.dart';
import 'package:app/users/users.dart';
import 'package:app/users_events/users_events.dart';
import 'package:app/utils.dart';

class StandardPollCard extends StatelessWidget {
  const StandardPollCard(
      {super.key, required this.poll, this.initiallyExpanded = false});
  final Poll poll;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final maxVotes =
        poll.options.values.fold(0, (a, b) => max(a, b.votes.length));
    final elements = <Widget>[
      for (var o in poll.orderedOptions)
        PollOptionWidget(
            option: o,
            maxVotes: maxVotes,
            eventId: poll.eventId,
            multipleChoice: poll.multipleChoice)
    ];
    elements.add(NewPollOptionField(
      pollId: poll.id,
      eventId: poll.eventId,
      padding: const EdgeInsets.only(left: 10, right: 10),
    ));
    return Card(
      margin: const EdgeInsets.all(10),
      child: Column(
        children: [
          Theme(
              data:
                  Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                  leading: const Icon(Icons.poll),
                  title: Text(poll.title,
                      style: Theme.of(context).textTheme.titleMedium),
                  initiallyExpanded: initiallyExpanded,
                  children: elements)),
          const Divider(height: 0),
          TextButton(
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => StandardPollScreen(
                        pollId: poll.id, eventId: poll.eventId))),
            style: ButtonStyle(
                textStyle: WidgetStatePropertyAll(
                    Theme.of(context).textTheme.titleMedium)),
            child: Text(AppLocalizations.of(context)!.pollSeeDetails),
          )
        ],
      ),
    );
  }
}

class PollOptionWidget extends StatelessWidget {
  const PollOptionWidget(
      {super.key,
      required this.option,
      required this.maxVotes,
      required this.eventId,
      required this.multipleChoice});
  final PollOption option;
  final int eventId;
  final int maxVotes;
  final bool multipleChoice;

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.read<UsersBloc>().userId;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Checkbox(
          value: option.votes.containsKey(currentUserId),
          shape: multipleChoice ? null : const CircleBorder(),
          onChanged: (value) {
            if (value == null || currentUserId == null) return;
            if (value) {
              context.read<PollsBloc>().add(PollsCreateOrEditVote(
                  eventId: eventId,
                  pollId: option.pollId,
                  optionId: option.id));
            } else {
              context.read<PollsBloc>().add(PollsDeleteVote(
                  eventId: eventId,
                  pollId: option.pollId,
                  optionId: option.id,
                  userId: currentUserId));
            }
          }),
      title: Row(children: [
        SizedBox(
            width: MediaQuery.of(context).size.width * 0.5,
            child: Text(option.name,
                style: Theme.of(context).textTheme.bodyLarge)),
        const Spacer(),
        AvatarsList(
            usersIds: option.votes.keys.toList(),
            keepCurrent: true,
            maxDisplayed: 2,
            showExtraNumber: false),
        Text(' ${option.votes.length}',
            style: Theme.of(context).textTheme.labelMedium),
      ]),
      subtitle: LinearProgressIndicator(
          minHeight: 10,
          borderRadius: BorderRadius.circular(10),
          value: maxVotes == 0 ? 0 : option.votes.length / maxVotes),
      onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (context) =>
                  StandardPollScreen(pollId: option.pollId, eventId: eventId))),
    );
  }
}

class StandardPollScreen extends StatelessWidget {
  const StandardPollScreen(
      {super.key, required this.pollId, required this.eventId});
  final int pollId;
  final int eventId;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final localization = AppLocalizations.of(context)!;
    return BasePollScreenListener(
        child: ColorSwap(
            child: Scaffold(
      backgroundColor: colors.brightness == Brightness.dark
          ? colors.surface
          : Colors.grey[100],
      appBar: AppBar(
        title: Text(localization.pollDetailsScreenTitle),
        actions: [
          PollMenuAnchor(
            pollId: pollId,
            eventId: eventId,
            pollType: PollType.standard,
          )
        ],
      ),
      body: BlocSelector<PollsBloc, PollsState, Poll?>(
          selector: (state) => state.polls[eventId]?[pollId],
          builder: (context, poll) {
            if (poll == null) {
              return Center(child: Text(localization.error));
            }
            final numUsersWhoVoted = poll.options.values
                .expand((op) => op.votes.keys)
                .toSet()
                .length;
            final sortedOptions = poll.options.values.toList()
              ..sort((a, b) => b.votes.length.compareTo(a.votes.length));
            return ListView.separated(
                itemCount: poll.options.length + 2,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  late Widget widget;
                  if (index == 0) {
                    widget = Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(poll.title,
                                  style:
                                      Theme.of(context).textTheme.titleMedium),
                              BlocSelector<UsersEventsBloc, UsersEventsState,
                                  int>(
                                selector: (state) =>
                                    state.usersEvents[eventId]?.length ?? 0,
                                builder: (context, denominator) => Text(
                                    localization.pollNumWhoVoted(
                                        numUsersWhoVoted, denominator)),
                              ),
                              Text(
                                  localization.pollCreatedBy(
                                      getUserName(context, poll.creatorId)),
                                  style: const TextStyle(color: Colors.grey)),
                            ]));
                  } else if (index == poll.options.length + 1) {
                    widget = NewPollOptionField(
                      pollId: pollId,
                      eventId: eventId,
                      padding: const EdgeInsets.only(left: 15, right: 15),
                    );
                  } else {
                    widget = PollOptionDetails(sortedOptions[index - 1],
                        eventId: eventId);
                  }
                  return ColoredBox(color: colors.surface, child: widget);
                });
          }),
    )));
  }
}

class PollOptionDetails extends StatelessWidget {
  const PollOptionDetails(this.option, {super.key, required this.eventId});
  final PollOption option;
  final int eventId;

  @override
  Widget build(BuildContext context) {
    final numVotes = option.votes.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                      child: Text(option.name,
                          style: Theme.of(context).textTheme.titleMedium)),
                  Text(AppLocalizations.of(context)!
                      .pollOptionNumVotes(numVotes)),
                  OptionDeleteButton(option: option, eventId: eventId)
                ])),
        numVotes > 0 ? const Divider(height: 0) : const SizedBox.shrink(),
        for (int userId in option.votes.keys)
          ListTile(
            leading: UserAvatar(userId),
            title: Text(getUserName(context, userId)),
          )
      ],
    );
  }
}

class OptionDeleteButton extends StatelessWidget {
  const OptionDeleteButton(
      {super.key, required this.option, required this.eventId});
  final PollOption option;
  final int eventId;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return BlocSelector<UsersEventsBloc, UsersEventsState, bool>(
        selector: (state) => state.isOrganizer(eventId),
        builder: (context, isAdmin) => !isAdmin &&
                context
                        .read<PollsBloc>()
                        .state
                        .polls[eventId]?[option.pollId]
                        ?.creatorId !=
                    context.read<UsersBloc>().userId
            ? const SizedBox.shrink()
            : IconButton(
                onPressed: () => showDialog(
                    context: context,
                    builder: (context) => BlocListener<PollsBloc, PollsState>(
                        listener: (context, state) {
                          if (state.status == PollStatus.optionDelete) {
                            Navigator.pop(context);
                          }
                        },
                        child: AlertDialog(
                          title: Text(
                              loc.pollOptionDeleteDialogTitle(option.name)),
                          content: option.votes.isEmpty
                              ? null
                              : Text(loc.pollOptionDeleteDialogContent(
                                  option.votes.length)),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: Text(loc.cancel)),
                            TextButton(
                                onPressed: () => context.read<PollsBloc>().add(
                                    PollsDeleteOption(
                                        eventId: eventId,
                                        pollId: option.pollId,
                                        optionId: option.id)),
                                child: Text(loc.delete))
                          ],
                        ))),
                icon: const Icon(Icons.delete),
                iconSize: 20,
                color: Colors.grey,
                visualDensity:
                    const VisualDensity(vertical: -4, horizontal: -4),
              ));
  }
}
