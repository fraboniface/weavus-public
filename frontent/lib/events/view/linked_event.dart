import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'package:app/events/events.dart';
import 'package:app/users_events/users_events.dart';
import 'package:app/utils.dart';

class LinkedEvent extends StatefulWidget {
  const LinkedEvent(
      {super.key, required this.publicId, this.fromClipboard = false});
  final String? publicId;
  final bool fromClipboard;

  @override
  State<LinkedEvent> createState() => _LinkedEventState();
}

class _LinkedEventState extends State<LinkedEvent> {
  late JoinEventCubit _cubit;
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _cubit = JoinEventCubit(
        eventsRepository: context.read<EventsRepository>(),
        usersEventsRepository: context.read<UsersEventsRepository>());

    _validateAndSearch(widget.publicId);
  }

  void _validateAndSearch(String? link) {
    if (link == null) {
      _cubit.noLink();
      return;
    }

    String? publicId = link;
    if (widget.fromClipboard) {
      publicId = _cubit.parseLink(publicId);
    }
    if (publicId == null) return;
    final actualPublicId = _cubit.decode(publicId);
    if (actualPublicId == null) return;

    final existing = context
        .read<EventsBloc>()
        .state
        .events
        .values
        .where((e) => e.publicId == actualPublicId);

    if (existing.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
        Navigator.pop(context);
        openEvent(context, existing.first.id);
      });
    } else {
      _cubit.fetchFromLink(publicId);
    }
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final localization = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    return MultiBlocListener(
        listeners: [
          BlocListener<JoinEventCubit, JoinEventState>(
              bloc: _cubit,
              listener: (context, state) {
                switch (state) {
                  case JoinEventJoinFailed _:
                    showErrorSnackBar(
                        localization.errorOccurred, messenger, colors);
                    break;
                  case JoinEventJoined _:
                    showSuccessSnackBar(
                        localization.joinSuccessMessage(state.event!.title),
                        messenger,
                        colors);
                    context
                        .read<UsersEventsBloc>()
                        .add(UserEventAdded(state.userEvent!));
                    context.read<EventsBloc>().add(SyncEvent(state.event!.id));
                    break;
                  default:
                }
              }),
          BlocListener<EventsBloc, EventsState>(listener: (context, state) {
            final int? eventId = _cubit.state.event?.id;
            if (eventId != null && state.synchronizedEventId == eventId) {
              Navigator.maybePop(context);
              openEvent(context, eventId);
            }
          }),
        ],
        child: Scaffold(
            extendBodyBehindAppBar: true,
            appBar: AppBar(backgroundColor: Colors.transparent),
            body: BlocBuilder<JoinEventCubit, JoinEventState>(
                bloc: _cubit,
                builder: (context, state) {
                  switch (state) {
                    case JoinEventInitial _:
                      return Center(
                          child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                            Text(localization.joinFetching),
                            const Padding(padding: EdgeInsets.all(20)),
                            const CircularProgressIndicator()
                          ]));
                    case JoinEventNotAnId _:
                      return Padding(
                          padding: const EdgeInsets.all(50),
                          child: Center(
                              child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                Text(
                                  localization.joinScreenTitle,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 30),
                                    child: TextField(
                                      controller: _controller,
                                      decoration: InputDecoration(
                                          hintText:
                                              localization.joinPasteLinkHere),
                                    )),
                                Row(children: [
                                  Expanded(
                                      child: FilledButton(
                                          onPressed: () => _validateAndSearch(
                                              _controller.text),
                                          child: Text(
                                              localization.joinButtonLabel)))
                                ])
                              ])));
                    case JoinEventNotFound _:
                      return Padding(
                          padding: const EdgeInsets.all(50),
                          child: Center(
                              child: Text(localization.joinNoCorrespondance,
                                  textAlign: TextAlign.center,
                                  style:
                                      Theme.of(context).textTheme.titleLarge)));
                    default:
                      return Column(children: [
                        Expanded(
                            child: EventInfo(
                                linkedEvent: state.event!, fromLink: true)),
                        LinkedEventButtons(
                            eventId: state.event!.id, cubit: _cubit)
                      ]);
                  }
                })));
  }
}

class LinkedEventButtons extends StatelessWidget {
  const LinkedEventButtons(
      {super.key, required this.eventId, required this.cubit});
  final int eventId;
  final JoinEventCubit cubit;

  @override
  Widget build(BuildContext context) {
    return Padding(
        padding: const EdgeInsets.all(10),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          Expanded(
              child: FilledButton.icon(
                  onPressed: () => Navigator.pop(context, false),
                  icon: const Icon(Icons.close),
                  label: Text(AppLocalizations.of(context)!.close),
                  style: ButtonStyle(
                      foregroundColor: WidgetStatePropertyAll(
                          Theme.of(context).colorScheme.onErrorContainer),
                      backgroundColor: WidgetStatePropertyAll(
                          Theme.of(context).colorScheme.errorContainer)))),
          const Padding(padding: EdgeInsets.all(5)),
          Expanded(
              child: FilledButton.icon(
                  style: ButtonStyle(
                      foregroundColor: WidgetStatePropertyAll(
                          Theme.of(context).colorScheme.onTertiaryContainer),
                      backgroundColor: WidgetStatePropertyAll(
                          Theme.of(context).colorScheme.tertiaryContainer)),
                  onPressed: () => cubit.join(eventId),
                  icon: const Icon(Icons.check),
                  label: Text(AppLocalizations.of(context)!.joinButtonLabel))),
        ]));
  }
}
