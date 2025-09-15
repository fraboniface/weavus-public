import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'package:app/events/events.dart';
import 'package:app/general/general.dart';
import 'package:app/polls/polls.dart';
import 'package:app/users_events/users_events.dart';
import 'package:app/utils.dart';

class PollsList extends StatelessWidget {
  const PollsList({super.key, required this.eventId});
  final int eventId;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final loc = AppLocalizations.of(context)!;
    return BlocListener<PollsBloc, PollsState>(
        listenWhen: (previous, current) =>
            previous.errorCounter != current.errorCounter,
        listener: (context, state) {
          if (state.status == PollStatus.error) {
            showErrorSnackBar(
                loc.errorOccurred, ScaffoldMessenger.of(context), colors);
          }
        },
        child: Builder(builder: (context) {
          final polls = context.select<PollsBloc, List<Poll>>(
              (bloc) => bloc.state.orderedPolls(eventId));
          final isOrganizer = context.select<UsersEventsBloc, bool>(
              (bloc) => bloc.state.isOrganizer(eventId));
          final centralized = context.select<EventsBloc, bool>(
              (bloc) => bloc.state.events[eventId]?.centralized ?? true);

          return ColorSwap(
              child: Scaffold(
            body: polls.isEmpty
                ? Center(
                    child: centralized && !isOrganizer
                        ? Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 30),
                            child: Text(loc.pollsPlaceholder,
                                style: Theme.of(context).textTheme.bodyLarge))
                        : PollTypeWidget(eventId: eventId, popTwice: false))
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 100),
                    itemCount: polls.length,
                    itemBuilder: (context, index) =>
                        PollCard(polls[index], initiallyExpanded: index == 0)),
            floatingActionButton: centralized && !isOrganizer
                ? null
                : FloatingActionButton(
                    onPressed: () => showDialog(
                        context: context,
                        builder: (context) => Dialog(
                            child: ColorSwap(
                                child: PollTypeWidget(eventId: eventId)))),
                    child: const Icon(Icons.add),
                  ),
          ));
        }));
  }
}

class PollCard extends StatelessWidget {
  const PollCard(this.poll, {super.key, this.initiallyExpanded = false});
  final Poll poll;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    switch (poll.pollType) {
      case PollType.notes || PollType.date || PollType.teams:
        return const SizedBox.shrink(); // not implemented yet
      case PollType.todo:
        return TodoCard(poll: poll, initiallyExpanded: initiallyExpanded);
      case PollType.standard:
        return StandardPollCard(
            poll: poll, initiallyExpanded: initiallyExpanded);
    }
  }
}

class BasePollScreenListener extends StatelessWidget {
  const BasePollScreenListener({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final localization = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    return BlocListener<PollsBloc, PollsState>(
        listener: (context, state) {
          if (state.status == PollStatus.error) {
            showErrorSnackBar(localization.errorOccurred, messenger, colors);
          } else if (state.status == PollStatus.pollDeleted) {
            showInfoSnackBar(localization.deleted, messenger);
            Navigator.pop(context);
          }
        },
        child: child);
  }
}

class NewPollOptionField extends StatefulWidget {
  const NewPollOptionField(
      {super.key,
      required this.pollId,
      required this.eventId,
      this.padding = const EdgeInsets.only(left: 20)});
  final int pollId;
  final int eventId;
  final EdgeInsets padding;

  @override
  State<NewPollOptionField> createState() => _NewPollOptionFieldState();
}

class _NewPollOptionFieldState extends State<NewPollOptionField> {
  final _newOptionController = TextEditingController();
  String _optionName = '';

  @override
  void initState() {
    super.initState();
    _newOptionController.addListener(() {
      setState(() {
        _optionName = _newOptionController.text;
      });
    });
  }

  @override
  void dispose() {
    _newOptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
        padding: widget.padding,
        child: Row(children: [
          IconButton.filled(
              iconSize: 20,
              visualDensity: const VisualDensity(horizontal: -4, vertical: -1),
              onPressed: _optionName.isEmpty
                  ? null
                  : () {
                      context.read<PollsBloc>().add(PollsCreateOrEditOption(
                          eventId: widget.eventId,
                          pollId: widget.pollId,
                          name: _optionName));
                      _newOptionController.clear();
                    },
              icon: const Icon(Icons.add)),
          const Padding(padding: EdgeInsets.only(right: 10)),
          Expanded(
              child: TextField(
                  maxLines: null,
                  controller: _newOptionController,
                  textCapitalization: TextCapitalization.sentences,
                  style: Theme.of(context).textTheme.titleMedium,
                  onTapOutside: (_) => FocusScope.of(context).unfocus(),
                  decoration: InputDecoration(
                      hintText: AppLocalizations.of(context)!.add,
                      border: InputBorder.none))),
        ]));
  }
}

class PollTypeWidget extends StatelessWidget {
  const PollTypeWidget(
      {super.key, required this.eventId, this.popTwice = true});
  final int eventId;
  final bool popTwice;

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                localization.pollCreateTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              ListTile(
                leading: const Icon(Icons.poll),
                title: Text(localization.pollCreateStandard),
                trailing: const Icon(Icons.keyboard_arrow_right),
                selected: true,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (context) => StandardPollForm(eventId: eventId))),
              ),
              ListTile(
                leading: const Icon(Icons.task_alt),
                title: Text(localization.pollCreateTodo),
                trailing: const Icon(Icons.keyboard_arrow_right),
                selected: true,
                onTap: () => showDialog(
                    context: context,
                    builder: (context) => TodoCreateDialog(
                          eventId: eventId,
                          popTwice: popTwice,
                        )),
              ),
            ]));
  }
}

class PollMenuAnchor extends StatelessWidget {
  const PollMenuAnchor(
      {super.key,
      required this.pollId,
      required this.eventId,
      required this.pollType});
  final int pollId;
  final int eventId;
  final PollType pollType;

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    final title = pollType == PollType.todo
        ? localization.pollDeleteDialogTitleTodo
        : localization.pollDeleteDialogTitleStandard;
    String? pollTitle =
        context.read<PollsBloc>().state.polls[eventId]?[pollId]?.title;
    return Builder(builder: (context) {
      final isOrganizer = context.select<UsersEventsBloc, bool>(
          (bloc) => bloc.state.isOrganizer(eventId));
      final centralized = context.select<EventsBloc, bool>(
          (bloc) => bloc.state.events[eventId]?.centralized ?? true);
      return Visibility(
        visible: isOrganizer || !centralized,
        child: MenuAnchor(
          menuChildren: [
            Visibility(
              visible: pollType == PollType.todo,
              child: MenuItemButton(
                onPressed: () => showDialog(
                    context: context,
                    builder: (context) => TodoCreateDialog(
                          eventId: eventId,
                          pollId: pollId,
                          currentName: pollTitle!,
                          popTwice: false,
                        )),
                child: Text(localization.rename),
              ),
            ),
            MenuItemButton(
                onPressed: () => showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(title),
                        content: Text(localization.pollDeleteDialogContent),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text(localization.cancel)),
                          TextButton(
                              onPressed: () {
                                context.read<PollsBloc>().add(PollsDelete(
                                    eventId: eventId, pollId: pollId));
                                Navigator.pop(context);
                              },
                              child: Text(localization.pollDeleteDialogConfirm))
                        ],
                      ),
                    ),
                child: Text(
                  localization.delete,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ))
          ],
          builder: (context, controller, child) {
            return IconButton(
              onPressed: () {
                if (controller.isOpen) {
                  controller.close();
                } else {
                  controller.open();
                }
              },
              icon: const Icon(Icons.more_vert),
            );
          },
        ),
      );
    });
  }
}
