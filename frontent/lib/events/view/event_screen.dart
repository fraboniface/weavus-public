import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';

import 'package:app/chats/chats.dart';
import 'package:app/expenses/expenses.dart';
import 'package:app/events/events.dart';
import 'package:app/general/general.dart';
import 'package:app/media/media.dart';
import 'package:app/polls/polls.dart';
import 'package:app/users_events/users_events.dart';

const numTabs = 5;

class EventScreen extends StatefulWidget {
  const EventScreen(
      {super.key,
      required this.eventId,
      this.initialTabIndex = 0,
      this.iconSize = 32});
  final int eventId;
  final int initialTabIndex;
  final double iconSize;

  @override
  State<EventScreen> createState() => _EventScreenState();
}

class _EventScreenState extends State<EventScreen>
    with TickerProviderStateMixin {
  late int _index;
  late ChatsBloc _chatsBloc;

  @override
  void initState() {
    super.initState();
    _index = widget.initialTabIndex;
    _chatsBloc = context.read<ChatsBloc>();
    context.read<EventsBloc>().add(SyncEvent(widget.eventId));
  }

  @override
  void dispose() {
    _chatsBloc.add(const ChatsSetRepliedMessageId(null));
    _chatsBloc.add(const ChatsSetEditedMessageId(null));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final eventId = widget.eventId;
    final localization = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      key: ValueKey(eventId),
      extendBodyBehindAppBar: _index == 0,
      appBar: AppBar(
          elevation: 0,
          backgroundColor: _index == 0 ? Colors.transparent : null,
          leading: IconButton(
              color: colors.secondary,
              style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  backgroundColor: WidgetStatePropertyAll(colors.surface),
                  foregroundColor: WidgetStatePropertyAll(colors.onSurface)),
              onPressed: () => ModalRoute.of(context)!.canPop
                  ? Navigator.pop(context)
                  : context.go('/'),
              icon: const Icon(Icons.close)),
          title: _index == 0
              ? null
              : BlocSelector<EventsBloc, EventsState, String>(
                  selector: (state) =>
                      state.events[eventId]?.title ?? localization.unknown,
                  builder: (context, state) => Text(state))),
      body: _getSelectedTab(),
      bottomNavigationBar: Builder(
        builder: (context) {
          final UserEvent? userEvent =
              context.select<UsersEventsBloc, UserEvent?>(
                  (bloc) => bloc.state.get(eventId));

          if (userEvent == null) return const SizedBox.shrink();

          final bool infoUnread = context.select<EventsBloc, bool>((bloc) =>
              bloc.state
                  .isUnread(eventId, userEvent.lastSeenInfo, userEvent.userId));

          final int unreadMessages = _index == 1
              ? 0
              : context.select<ChatsBloc, int>((bloc) => bloc.state
                  .messagesSince(
                      eventId, userEvent.lastSeenChat, userEvent.userId));

          final Event? event = context
              .select<EventsBloc, Event?>((bloc) => bloc.state.events[eventId]);
          final int? coverId = event?.coverMediaId;
          final int unseenMedia = _index == 4 &&
                  userEvent.participation != ParticipationStatus.initial
              ? 0
              : context.select<MediaBloc, int>((bloc) => bloc.state.mediaSince(
                  eventId, userEvent.lastSeenGallery,
                  currentUserId: userEvent.userId, coverId: coverId));

          final currency = event?.currency ?? 'EUR';

          final tabs = <Widget>[
            Badge(
                offset: const Offset(0, 2),
                isLabelVisible: infoUnread,
                child: IconButton(
                    onPressed: () => _setIndex(0),
                    icon: getTabIcon(Icons.info, 0))),
            Badge(
                offset: const Offset(0, 2),
                label: Text(unreadMessages.toString()),
                isLabelVisible: unreadMessages > 0,
                child: IconButton(
                    onPressed: () => _setIndex(1),
                    icon: getTabIcon(Icons.chat, 1))),
            IconButton(
                onPressed: () => _setIndex(2), icon: getTabIcon(Icons.poll, 2)),
            IconButton(
                onPressed: () => _setIndex(3),
                icon: getTabIcon(getCurrencyIcon(currency), 3)),
            Badge(
                offset: const Offset(0, 2),
                label: Text(unseenMedia.toString()),
                isLabelVisible: unseenMedia > 0,
                child: IconButton(
                    onPressed: () => _setIndex(4),
                    icon: getTabIcon(Icons.photo, 4))),
          ];
          return SafeArea(
              child:
                  Wrap(alignment: WrapAlignment.spaceEvenly, children: tabs));
        },
      ),
    );
  }

  void _setIndex(int index) {
    setState(() {
      _index = index;
    });
  }

  Icon getTabIcon(IconData iconData, int index) => Icon(iconData,
      size: widget.iconSize,
      color: _index == index ? Theme.of(context).colorScheme.secondary : null);

  Widget _getSelectedTab() {
    final eventId = widget.eventId;
    final usersEventsBloc = context.read<UsersEventsBloc>();
    switch (_index) {
      case 0:
        return StatefulWrapper(
            key: const ValueKey('event_info_tab'),
            onInit: () =>
                usersEventsBloc.add(EventRead(eventId, tellBackend: false)),
            onDispose: () => usersEventsBloc.add(EventRead(eventId)),
            child: EventInfo(eventId: eventId));
      case 1:
        return HideIfNotReplied(
            eventId: eventId,
            child: StatefulWrapper(
                key: const ValueKey('event_chat_tab'),
                onInit: () =>
                    usersEventsBloc.add(ChatRead(eventId, tellBackend: false)),
                onDispose: () => usersEventsBloc.add(ChatRead(eventId)),
                child: EventChat(eventId: eventId)));
      case 2:
        return HideIfNotReplied(
            eventId: eventId, child: PollsList(eventId: eventId));
      case 3:
        return HideIfNotReplied(
            eventId: eventId, child: EventExpenses(eventId: eventId));
      case 4:
        return HideIfNotReplied(
            eventId: eventId,
            child: StatefulWrapper(
                key: const ValueKey('event_gallery_tab'),
                onInit: () => usersEventsBloc
                    .add(GallerySeen(eventId, tellBackend: false)),
                onDispose: () => usersEventsBloc.add(GallerySeen(eventId)),
                child: EventGallery(eventId: eventId)));
      default:
        return Center(
            child: Text(AppLocalizations.of(context)!.tabDoesNotExist));
    }
  }
}
