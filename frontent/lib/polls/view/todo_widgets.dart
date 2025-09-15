import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'package:app/events/events.dart';
import 'package:app/general/general.dart';
import 'package:app/polls/polls.dart';
import 'package:app/users/users.dart';
import 'package:app/users_events/users_events.dart';
import 'package:app/utils.dart';

class TodoCreateDialog extends StatefulWidget {
  const TodoCreateDialog(
      {super.key,
      required this.eventId,
      this.pollId,
      this.currentName,
      this.popTwice = true});
  final int eventId;
  final int? pollId;
  final String? currentName;
  final bool popTwice;

  @override
  State<TodoCreateDialog> createState() => _TodoCreateDialogState();
}

class _TodoCreateDialogState extends State<TodoCreateDialog> {
  final _controller = TextEditingController();
  String _text = '';

  @override
  void initState() {
    super.initState();
    if (widget.currentName != null) {
      _controller.text = widget.currentName!;
    }
    _controller.addListener(() {
      setState(() {
        _text = _controller.text;
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    final nav = Navigator.of(context);
    return BlocListener<PollsBloc, PollsState>(
        listener: (context, state) {
          if (state.status == PollStatus.pollSuccess) {
            nav.pop();
            if (widget.popTwice) {
              nav.pop();
            }
          }
        },
        child: AlertDialog(
          title: Text(widget.pollId != null
              ? localization.pollTodoRenameDialogTitle
              : localization.pollTodoCreateDialogTitle),
          content: TextField(
            controller: _controller,
            textCapitalization: TextCapitalization.sentences,
            autofocus: true,
            decoration: InputDecoration(
                hintText: localization.pollTodoCreateDialogHint),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(localization.cancel)),
            BlocSelector<PollsBloc, PollsState, bool>(
              selector: (state) => state.status == PollStatus.loading,
              builder: (context, isLoading) => isLoading
                  ? const CircularProgressIndicator()
                  : TextButton(
                      onPressed: _text.isEmpty ||
                              (widget.currentName != null &&
                                  _text == widget.currentName)
                          ? null
                          : () {
                              if (widget.pollId == null) {
                                context.read<PollsBloc>().add(PollsCreate(
                                    eventId: widget.eventId,
                                    title: _controller.text,
                                    pollType: PollType.todo));
                              } else {
                                context.read<PollsBloc>().add(PollsPatch(
                                    eventId: widget.eventId,
                                    pollId: widget.pollId!,
                                    title: _controller.text));
                              }
                            },
                      child: Text(widget.pollId != null
                          ? localization.rename
                          : localization.create)),
            )
          ],
        ));
  }
}

class TodoCard extends StatelessWidget {
  const TodoCard(
      {super.key, required this.poll, this.initiallyExpanded = false});
  final Poll poll;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(10),
      child: Column(
        children: [
          Theme(
              data:
                  Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                  leading: const Icon(Icons.task_alt),
                  title: Text(poll.title,
                      style: Theme.of(context).textTheme.titleMedium),
                  initiallyExpanded: initiallyExpanded,
                  children: [
                    TodoList(
                      key: ValueKey(poll.id),
                      pollId: poll.id,
                      eventId: poll.eventId,
                      disableScroll: true,
                    )
                  ])),
          const Divider(height: 0),
          TextButton(
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) =>
                        BasePollScreenListener(child: TodoScreen(poll: poll)))),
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

class TodoScreen extends StatelessWidget {
  const TodoScreen({super.key, required this.poll});
  final Poll poll;

  @override
  Widget build(BuildContext context) {
    return ColorSwap(
        child: Scaffold(
            appBar: AppBar(
              title: Text(AppLocalizations.of(context)!.pollTodoScreenTitle),
              actions: [
                PollMenuAnchor(
                  pollId: poll.id,
                  eventId: poll.eventId,
                  pollType: PollType.todo,
                )
              ],
            ),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                    padding:
                        const EdgeInsets.only(left: 23, bottom: 10, top: 5),
                    child: BlocSelector<PollsBloc, PollsState, String?>(
                        selector: (state) =>
                            state.polls[poll.eventId]?[poll.id]?.title,
                        builder: (context, title) => Text(title ?? poll.title,
                            style: Theme.of(context).textTheme.titleMedium))),
                Padding(
                    padding:
                        const EdgeInsets.only(left: 23, bottom: 10, top: 5),
                    child: Text(
                        AppLocalizations.of(context)!.pollCreatedBy(
                            getUserName(context, poll.creatorId)),
                        style: const TextStyle(color: Colors.grey))),
                Expanded(
                    child: TodoList(pollId: poll.id, eventId: poll.eventId))
              ],
            )));
  }
}

class TodoList extends StatelessWidget {
  const TodoList(
      {super.key,
      required this.pollId,
      required this.eventId,
      this.disableScroll = false});
  final int pollId;
  final int eventId;
  final bool disableScroll;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<PollsBloc, PollsState, Poll?>(
        selector: (state) => state.polls[eventId]?[pollId],
        builder: (context, poll) {
          if (poll == null) return const SizedBox.shrink();
          final sortedItems = poll.options.values.toList()
            ..sort((a, b) => a.id.compareTo(b.id));
          return ListView.builder(
              shrinkWrap: true,
              physics:
                  disableScroll ? const NeverScrollableScrollPhysics() : null,
              itemCount: sortedItems.length + 1,
              itemBuilder: (context, index) {
                if (index == sortedItems.length) {
                  return NewPollOptionField(
                      pollId: poll.id,
                      eventId: poll.eventId,
                      padding: const EdgeInsets.only(left: 18, right: 10));
                }
                return TodoItem(
                    item: sortedItems[index], eventId: poll.eventId);
              });
        });
  }
}

class TodoItem extends StatefulWidget {
  const TodoItem({super.key, required this.item, required this.eventId});
  final PollOption item;
  final int eventId;

  @override
  State<TodoItem> createState() => _TodoItemState();
}

class _TodoItemState extends State<TodoItem> {
  late final TextEditingController _controller;
  bool _editMode = false;
  bool _loading = false;
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.item.name);
  }

  @override
  void dispose() {
    try {
      _controller.dispose();
    } on FlutterError {
      // do nothing, prevents above line from throwing an error
      // if the controller was already disposed
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textStyle = Theme.of(context).textTheme.bodyLarge;
    final mainRow = GestureDetector(
        onTap: () {
          setState(() {
            _expanded = !_expanded;
          });
        },
        onLongPress: _editMode
            ? null
            : () {
                setState(() {
                  _editMode = true;
                });
              },
        child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(children: [
              Checkbox(
                value: widget.item.status == PollOptionStatus.selected,
                onChanged: (value) => context.read<PollsBloc>().add(
                    PollsPatchOptionStatus(
                        eventId: widget.eventId,
                        pollId: widget.item.pollId,
                        optionId: widget.item.id,
                        status: value!
                            ? PollOptionStatus.selected
                            : PollOptionStatus.initial)),
              ),
              Expanded(
                  child: _editMode
                      ? TextField(
                          controller: _controller,
                          style: textStyle,
                          autofocus: true)
                      : Text(widget.item.name, style: textStyle)),
              _loading
                  ? const SizedBox.square(
                      dimension: 25, child: CircularProgressIndicator())
                  : Visibility(
                      visible: _editMode,
                      child: IconButton(
                          visualDensity: const VisualDensity(horizontal: -4),
                          icon: Icon(Icons.check,
                              color: getDisabledColor(context), size: 20),
                          onPressed: () async {
                            if (_controller.text == widget.item.name) {
                              setState(() {
                                _editMode = false;
                              });
                            } else {
                              context
                                  .read<PollsBloc>()
                                  .add(PollsCreateOrEditOption(
                                    eventId: widget.eventId,
                                    optionId: widget.item.id,
                                    name: _controller.text,
                                  ));
                              setState(() => _loading = true);
                            }
                          })),
              IconButton(
                  icon: widget.item.votes.isEmpty
                      ? const Icon(Icons.person_add, color: Colors.grey)
                      : AvatarsList(
                          usersIds: widget.item.votes.keys.toList(),
                          maxDisplayed: 2,
                          keepCurrent: true,
                          spacingFactor: 1.5,
                        ),
                  onPressed: () {
                    setState(() {
                      _expanded = !_expanded;
                    });
                  })
            ])));

    late Widget itemWidget;
    if (_expanded) {
      final votes = _getVotesTiles();
      itemWidget = ColoredBox(
          color: colors.primaryContainer,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [mainRow, for (var v in votes) v],
          ));
    } else {
      itemWidget = mainRow;
    }

    return BlocListener<PollsBloc, PollsState>(
        listener: (context, state) {
          if (state.status == PollStatus.optionSuccess) {
            setState(() {
              _loading = false;
              _editMode = false;
            });
          }
        },
        child: Dismissible(
            key: ValueKey(itemWidget),
            direction: DismissDirection.startToEnd,
            background: ColoredBox(
                color: colors.error,
                child:
                    Row(mainAxisAlignment: MainAxisAlignment.start, children: [
                  const Padding(padding: EdgeInsets.only(left: 23)),
                  Icon(Icons.delete, color: colors.onError),
                ])),
            onDismissed: (_) {
              context.read<PollsBloc>().add(PollsDeleteOption(
                  eventId: widget.eventId,
                  pollId: widget.item.pollId,
                  optionId: widget.item.id));
              _controller.dispose();
            },
            child: itemWidget));
  }

  List<Widget> _getVotesTiles() {
    final localization = AppLocalizations.of(context)!;
    final currentUserId = context.read<UsersBloc>().userId;
    final isAdmin =
        context.read<UsersEventsBloc>().state.isOrganizer(widget.eventId);
    final votes = widget.item.votes.keys;
    final votesTiles = votes
        .toList()
        .map<Widget>((userId) => ListTile(
              contentPadding: const EdgeInsets.only(left: 20, right: 10),
              visualDensity: const VisualDensity(vertical: -4),
              leading: UserAvatar(userId),
              title: Text(getUserName(context, userId)),
              trailing: Visibility(
                  visible: isAdmin || userId == currentUserId,
                  child: IconButton(
                      icon: const Icon(Icons.close),
                      color: getDisabledColor(context),
                      iconSize: 20,
                      onPressed: () {
                        context.read<PollsBloc>().add(PollsDeleteVote(
                            eventId: widget.eventId,
                            pollId: widget.item.pollId,
                            optionId: widget.item.id,
                            userId: userId));
                      })),
            ))
        .toList();
    if (currentUserId != null && !votes.contains(currentUserId)) {
      votesTiles.add(TextButton.icon(
        icon: const Icon(Icons.add),
        label: Text(localization.pollTodoAddMyself),
        onPressed: () {
          context.read<PollsBloc>().add(PollsCreateOrEditVote(
              eventId: widget.eventId,
              pollId: widget.item.pollId,
              optionId: widget.item.id,
              userId: currentUserId));
        },
      ));
    }
    if (isAdmin) {
      Map<int, UserEvent> eventUsers =
          context.read<UsersEventsBloc>().state.usersEvents[widget.eventId] ??
              {};
      final set1 = votes.toSet()..remove(currentUserId);
      final set2 = eventUsers.keys.toSet()..remove(currentUserId);
      if (!setEquals(set1, set2)) {
        votesTiles.add(TextButton.icon(
            style: ButtonStyle(
                foregroundColor: WidgetStatePropertyAll(
                    Theme.of(context).colorScheme.secondary)),
            icon: const Icon(Icons.add),
            label: Text(localization.pollTodoAddOther),
            onPressed: () => showModalBottomSheet(
                isScrollControlled: true,
                context: context,
                builder: (context) => AssignUserToItemBottomSheet(
                    item: widget.item, eventId: widget.eventId))));
      }
    }
    return votesTiles;
  }
}

class AssignUserToItemBottomSheet extends StatelessWidget {
  const AssignUserToItemBottomSheet(
      {super.key, required this.item, required this.eventId});
  final PollOption item;
  final int eventId;

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    final event = context.read<EventsBloc>().state.events[eventId];
    if (event == null) return const SizedBox.shrink();

    Set<User> contacts =
        context.read<UsersBloc>().state.contacts.values.toSet();
    Map<int, UserEvent> eventUsers =
        context.read<UsersEventsBloc>().state.usersEvents[eventId] ?? {};
    contacts.removeWhere((u) => !eventUsers.containsKey(u.id));

    final votes = item.votes.keys;
    contacts.removeWhere((u) => votes.contains(u.id));
    if (contacts.isEmpty) {
      Navigator.pop(context);
    }

    return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.4,
        maxChildSize: 0.4,
        builder: (context, scrollController) => Column(children: [
              ListTile(
                  title: Text(localization
                      .pollTodoAddToItemBottomSheetTitle(item.name)),
                  titleTextStyle: Theme.of(context).textTheme.titleMedium),
              ColorSwap(
                  child: Expanded(
                      child: GuestList(
                isGroup: event.isGroup,
                centralized: event.centralized,
                contacts: contacts,
                eventUsers: eventUsers,
                onTap: (userId) {
                  context.read<PollsBloc>().add(PollsCreateOrEditVote(
                      eventId: eventId,
                      pollId: item.pollId,
                      optionId: item.id,
                      userId: userId));
                  Navigator.pop(context);
                },
              ))),
            ]));
  }
}
