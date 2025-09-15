import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'package:app/events/events.dart';
import 'package:app/users/users.dart';
import 'package:app/users_events/users_events.dart';

class MainInfoWidget extends StatelessWidget {
  const MainInfoWidget(
      {super.key, required this.event, required this.fromLink});
  final Event event;
  final bool fromLink;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Builder(builder: (context) {
      late final Map<int, UserEvent> eventUsers;
      late final Set<User> contacts;

      if (fromLink) {
        eventUsers = (event as EventModel).eventUsers;
        contacts = (event as EventModel).users.toSet();
      } else {
        eventUsers = context.select<UsersEventsBloc, Map<int, UserEvent>>(
            (bloc) => bloc.state.usersEvents[event.id] ?? {});
        contacts =
            context.watch<UsersBloc>().state.contactsWithCurrent.values.toSet();
      }

      final organizers =
          contacts.where((u) => eventUsers[u.id]?.isOrganizer == true).toList();
      final going = contacts
          .where(
              (u) => eventUsers[u.id]?.participation == ParticipationStatus.yes)
          .toList();
      final participants =
          event.centralized ? (Set.of(organizers)..addAll(going)) : going;

      final int numPeople = eventUsers.length;
      final int numParticipants = participants.length;

      late final String organizationString;
      if (event.centralized) {
        final initString = event.isGroup ? loc.groupsManagedBy : loc.organizeBy;
        final namesString = _getOrganizersString(loc, organizers);
        organizationString = "$initString $namesString";
      } else {
        organizationString =
            event.isGroup ? loc.managedCollectively : loc.organizedCollectively;
      }
      final userIsOrga =
          organizers.contains(context.read<UsersBloc>().state.currentUser);
      return Column(
        children: [
          ListTile(
            visualDensity: const VisualDensity(vertical: -4),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.person),
            title: Text(organizationString),
            selected: userIsOrga && event.centralized,
          ),
          if (!event.isGroup)
            ListTile(
                visualDensity: const VisualDensity(vertical: -4),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event),
                iconColor: event.start == null ? Colors.grey : null,
                textColor: event.start == null ? Colors.grey : null,
                title: Text(event.start != null
                    ? getEventDatesString(
                        context: context,
                        start: event.start,
                        end: event.end,
                        allDay: event.allDay,
                      )
                    : loc.dateNotDefined)),
          if (!event.isGroup) LocationTile(event.location),
          ListTile(
            visualDensity: const VisualDensity(vertical: -4),
            contentPadding: EdgeInsets.zero,
            isThreeLine: true,
            leading: const Icon(Icons.people),
            title: Text(event.isGroup
                ? loc.groupsNumMembers(numPeople)
                : loc.invitedSheetTitle(numPeople, numParticipants)),
            subtitle: AvatarsList(
                usersIds: <int>[for (var u in participants) u.id],
                radius: 16,
                keepCurrent: true),
            trailing: const Icon(Icons.arrow_right),
            onTap: () => showModalBottomSheet(
              context: context,
              useSafeArea: true,
              builder: (context) => RepliesBottomSheet(
                eventId: event.id,
                contacts: contacts,
                eventUsers: eventUsers,
                fromLink: fromLink,
              ),
            ),
          ),
        ],
      );
    });
  }

  String _getOrganizersString(AppLocalizations loc, List<User> organizers,
      {int maxDisplayed = 4}) {
    if (organizers.isEmpty) return '';
    final int numOrganizers = organizers.length;
    final int toDisplay =
        numOrganizers > maxDisplayed ? maxDisplayed : numOrganizers;

    var s = '';
    s += organizers.first.fullname;
    if (numOrganizers > 1) {
      for (var user in organizers.sublist(1, toDisplay)) {
        s += ', ${user.fullname}';
      }
      if (numOrganizers > maxDisplayed) {
        s += ' ${loc.organizeByAndMore(numOrganizers - maxDisplayed)}';
      }
    }
    return s;
  }
}
