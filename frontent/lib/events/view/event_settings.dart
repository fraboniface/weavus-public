import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'package:app/events/events.dart';
import 'package:app/users_events/users_events.dart';
import 'package:app/utils.dart';

class EventSettingsButton extends StatelessWidget {
  const EventSettingsButton({super.key, required this.eventId});
  final int eventId;

  @override
  Widget build(BuildContext context) {
    return IconButton(
        onPressed: () {
          showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              builder: (context) => EventSettingsBottomSheet(eventId: eventId));
        },
        icon: const Icon(Icons.settings));
  }
}

class EventSettingsBottomSheet extends StatelessWidget {
  const EventSettingsBottomSheet({super.key, required this.eventId});
  final int eventId;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final loc = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);

    return Builder(builder: (context) {
      final ue = context.select<UsersEventsBloc, UserEvent?>(
          (bloc) => bloc.state.get(eventId));
      final event = context
          .select<EventsBloc, Event?>((bloc) => bloc.state.events[eventId]);
      final isInCalendar = context.select<EventsBloc, bool>(
          (bloc) => bloc.state.calendarIds.containsKey(eventId));
      if (ue == null || event == null) return const SizedBox.shrink();
      return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          builder: (context, scrollController) => Scaffold(
              // the Scaffold is for snackbars to display properly
              primary: false,
              backgroundColor: Colors.transparent,
              body: CustomScrollView(
                controller: scrollController,
                slivers: [
                  SliverList(
                      delegate: SliverChildListDelegate([
                    _subHeading(context, loc.eventSettingsQuickActionsHeader),
                    Visibility(
                        visible: !(event.centralized &&
                            !ue.isOrganizer &&
                            !event.guestsCanInvite),
                        child: ListTile(
                            title: Text(loc.copyLink),
                            leading: const Icon(Icons.share),
                            onTap: () async {
                              await Clipboard.setData(
                                  ClipboardData(text: event.link));
                              showInfoSnackBar(loc.eventLinkCopied, messenger);
                            })),
                    if (event.hasDate)
                      ListTile(
                          selected: isInCalendar,
                          selectedColor: colors.tertiary,
                          title: Text(isInCalendar
                              ? loc.addedToCalendar
                              : loc.addToCalendar),
                          leading: Icon(isInCalendar
                              ? Icons.event_available
                              : Icons.edit_calendar),
                          onTap: () {
                            if (!isInCalendar) {
                              context
                                  .read<EventsBloc>()
                                  .add(AddToCalendar(event.id));
                            }
                          }),
                    if (ue.isOrganizer || !event.centralized)
                      ListTile(
                          title: Text(loc.edit),
                          leading: const Icon(Icons.edit),
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) =>
                                        EditEvent(event: event)));
                          }),
                    _subHeading(context, loc.eventSettingsNotificationsHeader),
                    SwitchListTile(
                        title: Text(loc.eventSettingsVisibilitySwitch),
                        value: !ue.hideEvent,
                        onChanged: (value) {
                          context
                              .read<UsersEventsBloc>()
                              .add(ToggleHidden(eventId));
                        }),
                    SwitchListTile(
                        title: Text(loc.eventSettingsNotificationsSwitch),
                        value: ue.notifications && !ue.hideEvent,
                        onChanged: ue.hideEvent
                            ? null
                            : (value) {
                                context
                                    .read<UsersEventsBloc>()
                                    .add(ToggleNotifications(eventId));
                              }),
                    if (ue.isOrganizer)
                      Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _subHeading(
                              context,
                              loc.eventSettingsOrganizationHeader,
                            ),
                            RadioListTile(
                                title: Text(loc
                                    .eventSettingsOrganizationCollectiveTitle),
                                subtitle: Text(loc
                                    .eventSettingsOrganizationCollectiveSubtitle),
                                value: false,
                                groupValue: event.centralized,
                                onChanged: (_) {
                                  context.read<EventsBloc>().add(
                                      PatchEventSettings(
                                          eventId: eventId,
                                          centralized: false));
                                }),
                            RadioListTile(
                                title: Text(loc
                                    .eventSettingsOrganizationCentralizedTitle),
                                subtitle: Text(event.isGroup
                                    ? loc
                                        .eventSettingsOrganizationCentralizedSubtitleGroup
                                    : loc
                                        .eventSettingsOrganizationCentralizedSubtitle),
                                value: true,
                                groupValue: event.centralized,
                                onChanged: (_) {
                                  context.read<EventsBloc>().add(
                                      PatchEventSettings(
                                          eventId: eventId, centralized: true));
                                }),
                            Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 15),
                                child: Text(event.isGroup
                                    ? loc.eventSettingsOrganizationDetailsGroup
                                    : loc.eventSettingsOrganizationDetails))
                          ]),
                    Visibility(
                        visible: event.centralized && ue.isOrganizer,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _subHeading(
                                context,
                                event.isGroup
                                    ? loc.eventSettingsPermissionsHeaderGroups
                                    : loc.eventSettingsPermissionsHeader),
                            /* SwitchListTile(
                                title:
                                    Text(loc.eventSettingsGuestsCanSeeGuests),
                                value: event.guestsCanSeeGuests,
                                onChanged: (value) {
                                  context.read<EventsBloc>().add(
                                      PatchEventSettings(
                                          eventId: eventId,
                                          guestsCanSeeGuests:
                                              !event.guestsCanSeeGuests));
                                }), */
                            SwitchListTile(
                                title: Text(loc.eventSettingsGuestsCanInvite),
                                value: event.guestsCanInvite,
                                onChanged: (value) {
                                  context.read<EventsBloc>().add(
                                      PatchEventSettings(
                                          eventId: eventId,
                                          guestsCanInvite:
                                              !event.guestsCanInvite));
                                }),
                            /*  SwitchListTile(
                                title: Text(
                                    loc.eventSettingsGuestsCanSendMessages),
                                value: event.guestsCanSendMessages,
                                onChanged: (value) {
                                  context.read<EventsBloc>().add(
                                      PatchEventSettings(
                                          eventId: eventId,
                                          guestsCanSendMessages:
                                              !event.guestsCanSendMessages));
                                }), */
                            Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 15),
                                child: Text(event.isGroup
                                    ? loc.eventSettingsPermissionsDetailsGroups
                                    : loc.eventSettingsPermissionsDetails))
                          ],
                        )),
                    _subHeading(context, loc.eventSettingsRiskyActions),
                    ListTile(
                      title: Text(loc.leave),
                      leading: const Icon(Icons.exit_to_app),
                      textColor: colors.error,
                      iconColor: colors.error,
                      onTap: () => showDialog(
                          context: context,
                          builder: (context) => QuitEventDialog(
                                eventId: event.id,
                                isGroup: event.isGroup,
                              )),
                    ),
                    if (ue.isOrganizer)
                      ListTile(
                        title: Text(
                            event.isGroup ? loc.groupsDelete : loc.eventDelete),
                        leading: const Icon(Icons.delete),
                        textColor: colors.error,
                        iconColor: colors.error,
                        onTap: () => _delete(context, event.isGroup),
                      ),
                  ]))
                ],
              )));
    });
  }

  Widget _subHeading(BuildContext context, String text) => Padding(
      padding: const EdgeInsets.only(left: 15, top: 15),
      child: Text(
        text,
        textAlign: TextAlign.left,
        style: Theme.of(context).textTheme.titleMedium,
      ));

  void _delete(BuildContext context, bool isGroup) async {
    final localization = AppLocalizations.of(context)!;
    final bloc = context.read<EventsBloc>();
    final confirm = await showDialog(
        context: context,
        builder: (BuildContext context) => AlertDialog(
                title: Text(isGroup
                    ? localization.groupsDeleteDialogTitle
                    : localization.eventDeleteDialogTitle),
                content: Text(isGroup
                    ? localization.groupsDeleteDialogContent
                    : localization.eventDeleteDialogContent),
                actions: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(localization.cancel,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface)),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(
                      isGroup
                          ? localization.groupsDeleteDialogConfirm
                          : localization.eventDeleteDialogConfirm,
                      style:
                          TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ),
                ]));
    if (confirm == true) {
      bloc.add(DeleteEvent(eventId));
    }
  }
}
