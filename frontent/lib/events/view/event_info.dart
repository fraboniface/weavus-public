import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_linkify/flutter_linkify.dart';
import 'package:go_router/go_router.dart';

import 'package:app/events/events.dart';
import 'package:app/media/media.dart';
import 'package:app/users_events/users_events.dart';
import 'package:app/utils.dart';

class EventInfo extends StatelessWidget {
  const EventInfo(
      {super.key, this.linkedEvent, this.eventId, this.fromLink = false});
  final EventModel? linkedEvent;
  final int? eventId;
  final bool fromLink;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final localization = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    return MultiBlocListener(
        listeners: [
          BlocListener<EventsBloc, EventsState>(
              listenWhen: (previous, current) =>
                  previous.status != current.status,
              listener: (context, state) {
                switch (state.status) {
                  case EventStatus.syncFailed:
                    if (fromLink) {
                      Navigator.of(context).pop(false);
                    } else {
                      showInfoSnackBar(
                          localization.syncFailedWarning, messenger);
                    }
                    break;
                  case EventStatus.addedToCalender:
                    showSuccessSnackBar(
                        localization.eventAddedToCalendar, messenger, colors);
                    break;
                  case EventStatus.errorAddingToCalendar ||
                        EventStatus.noCalendarFound:
                    showErrorSnackBar(localization.errorAddingEventToCalendar,
                        messenger, colors);
                    break;
                  case EventStatus.calendarPermissionNotGranted:
                    showErrorSnackBar(
                        localization.noCalendarPermission, messenger, colors);
                    break;
                  case EventStatus.eventDeleted:
                    showSuccessSnackBar(
                        localization.eventDeleteConfirmed, messenger, colors);
                    context.go('/');
                    break;
                  case EventStatus.groupDeleted:
                    showSuccessSnackBar(
                        localization.groupsDeletedSnackbarMessage,
                        messenger,
                        colors);
                    context.go('/');
                    break;
                  case EventStatus.deleteFailed || EventStatus.updateFailed:
                    showErrorSnackBar(
                        localization.errorOccurred, messenger, colors);
                    break;
                  default:
                }
              }),
          BlocListener<UsersEventsBloc, UsersEventsState>(
            listenWhen: (previous, current) =>
                previous.status != current.status,
            listener: (context, state) {
              switch (state.status) {
                case UserEventStatus.replyFailed:
                  showErrorSnackBar(
                      localization.replyFailed, messenger, colors);
                  break;
                case UserEventStatus.joined:
                  openEvent(context, linkedEvent!.id);
                  break;
                case UserEventStatus.joinFailed:
                  showErrorSnackBar(
                      localization.errorOccurred, messenger, colors);
                  break;
                case UserEventStatus.adminChangeFailed:
                  showErrorSnackBar(
                      localization.errorOccurred, messenger, colors);
                  break;
                case UserEventStatus.eventQuit || UserEventStatus.groupQuit:
                  {
                    showSuccessSnackBar(
                        state.status == UserEventStatus.eventQuit
                            ? localization.leftEvent
                            : localization.groupsQuitSnackbarMessage,
                        messenger,
                        colors);
                    if (ModalRoute.of(context)!.canPop) {
                      Navigator.pop(context);
                    } else {
                      context.go('/');
                    }
                    break;
                  }
                case UserEventStatus.failedToQuit:
                  showErrorSnackBar(
                      localization.errorOccurred, messenger, colors);
                default:
              }
            },
          ),
        ],
        child: Builder(builder: (context) {
          final userEvent = context.select<UsersEventsBloc, UserEvent?>(
              (bloc) => bloc.state.get(eventId));
          if (userEvent == null) return const SizedBox.shrink();
          final isOrganizer = userEvent.isOrganizer;
          late final Event event;
          Media? coverImage;
          if (fromLink) {
            if (linkedEvent == null) {
              return const SizedBox.shrink();
            } else {
              event = linkedEvent!;
              coverImage = (event as EventModel).cover;
            }
          } else {
            final candidate = context.select<EventsBloc, Event?>(
                (bloc) => bloc.state.events[eventId]);
            if (candidate == null) {
              return const SizedBox.shrink();
            } else {
              event = candidate;
              if (event.coverMediaId != null) {
                coverImage = context.select<MediaBloc, Media?>((bloc) =>
                    bloc.state.galleries[event.id]?[event.coverMediaId]);
              }
            }
          }

          return Scaffold(
              body: CustomScrollView(slivers: [
            SliverToBoxAdapter(
                child: Stack(
                    fit: StackFit.passthrough,
                    alignment: Alignment.bottomCenter,
                    children: [
                  GestureDetector(
                      onTap: event.coverMediaId == null
                          ? null
                          : () async => _openCoverImage(context, event),
                      child: EventCoverWidget(
                        eventId: event.id,
                        imageUrl:
                            (coverImage?.light ?? coverImage?.original)?.url,
                      )),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!fromLink &&
                            !event.isGroup &&
                            !(event.centralized && isOrganizer))
                          ParticipationMenuButton(eventId: event.id),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Expanded(
                                child: Text(event.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineMedium)),
                            if (!fromLink)
                              EventSettingsButton(eventId: event.id),
                          ],
                        ),
                      ],
                    ),
                  ),
                ])),
            SliverToBoxAdapter(
                child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20.0, vertical: 10),
                    child: MainInfoWidget(event: event, fromLink: fromLink))),
            SliverToBoxAdapter(
                child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0),
                    child: Column(
                      children: <Widget>[
                        Visibility(
                            visible: !fromLink &&
                                event.hasDate &&
                                ((event.centralized && isOrganizer) ||
                                    (userEvent.participation ==
                                            ParticipationStatus.maybe ||
                                        userEvent.participation ==
                                            ParticipationStatus.yes)),
                            child: CalendarButton(event: event)),
                        const Padding(padding: EdgeInsets.all(5)),
                        EventDescriptionWidget(description: event.description),
                      ],
                    ))),
          ]));
        }));
  }

  void _openCoverImage(BuildContext context, Event event) async {
    final media = context
        .read<MediaBloc>()
        .state
        .getMediaWithId(eventId: event.id, mediaId: event.coverMediaId!);
    if (media != null) {
      var tempGalleryCubit = GalleryCubit(
          eventId: event.id, mediaRepository: context.read<MediaRepository>());
      await Navigator.push(
          context,
          MaterialPageRoute(
              builder: (context) => FullScreenGallery(
                  eventId: event.id,
                  mediaList: [media],
                  currentIndex: 0,
                  galleryCubit: tempGalleryCubit)));
      tempGalleryCubit.close();
    }
  }
}

/// If event is in device calendar, shows nothing.
/// If not, shows an IconButton to add the event to the calendar.
/// If event.hasDate is false, shows nothing.
class CalendarButton extends StatelessWidget {
  const CalendarButton({super.key, required this.event});
  final Event event;

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    final color = Theme.of(context).colorScheme.secondary;
    return !event.hasDate
        ? const SizedBox.shrink()
        : BlocSelector<EventsBloc, EventsState, bool>(
            selector: (state) => state.calendarIds.containsKey(event.id),
            builder: (context, alreadyInCalendar) => alreadyInCalendar
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(children: [
                      Expanded(
                          child: OutlinedButton.icon(
                              icon: Icon(Icons.edit_calendar, color: color),
                              label: Text(localization.addToCalendar,
                                  style: TextStyle(color: color)),
                              onPressed: () {
                                context
                                    .read<EventsBloc>()
                                    .add(AddToCalendar(event.id));
                              }))
                    ]),
                  ));
  }
}

class QuitEventDialog extends StatelessWidget {
  const QuitEventDialog(
      {super.key, required this.eventId, required this.isGroup});
  final int eventId;
  final bool isGroup;

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(isGroup
          ? localization.groupsQuitDialogTitle
          : localization.leaveEventDialogTitle),
      // content is the same for groups and events for now, but if that changes
      // then the next line should account for isGroup
      content: Text(localization.leaveEventDialogContent),
      actions: [
        TextButton(
            style: ButtonStyle(
                foregroundColor: WidgetStatePropertyAll(
                    Theme.of(context).colorScheme.onSurface)),
            onPressed: () => Navigator.pop(context),
            child: Text(localization.cancel)),
        TextButton(
            style: ButtonStyle(
                foregroundColor: WidgetStatePropertyAll(
                    Theme.of(context).colorScheme.error)),
            onPressed: () {
              context
                  .read<UsersEventsBloc>()
                  .add(QuitEventRequested(eventId: eventId, isGroup: isGroup));
              Navigator.pop(context);
            },
            child: Text(isGroup
                ? localization.groupsQuitDialogConfirm
                : localization.leaveEventDialogConfirm)),
      ],
    );
  }
}

class EventDescriptionWidget extends StatelessWidget {
  const EventDescriptionWidget({super.key, required this.description});
  final String? description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return description?.isNotEmpty ?? false
        ? Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(30)),
            child: Row(children: [
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(AppLocalizations.of(context)!.eventDescription,
                        style: theme.textTheme.titleLarge),
                    const Padding(padding: EdgeInsets.symmetric(vertical: 5)),
                    SelectableLinkify(
                      linkStyle: TextStyle(
                          color: theme.colorScheme.primary,
                          decorationColor: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold),
                      onOpen: (link) async => openLink(link.url),
                      text: description!,
                      selectionControls: MaterialTextSelectionControls(),
                    ),
                  ]))
            ]))
        : const SizedBox.shrink();
  }
}
