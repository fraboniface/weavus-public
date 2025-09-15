import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'package:app/events/events.dart';
import 'package:app/users/users.dart';
import 'package:app/users_events/users_events.dart';

class RepliesBottomSheet extends StatelessWidget {
  const RepliesBottomSheet({
    super.key,
    required this.eventId,
    required this.contacts,
    required this.eventUsers,
    required this.fromLink,
  });
  final int eventId;
  final Set<User> contacts;
  final Map<int, UserEvent> eventUsers;
  final bool fromLink;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Builder(builder: (context) {
      final event = context
          .select<EventsBloc, Event?>((bloc) => bloc.state.events[eventId]);
      final reactiveEventUsers = fromLink
          ? eventUsers
          : context.select<UsersEventsBloc, Map<int, UserEvent>?>(
              (bloc) => bloc.state.usersEvents[eventId]);
      if (reactiveEventUsers == null || event == null) {
        return const SizedBox.shrink();
      }
      final numPeople = reactiveEventUsers.length;
      late final int numParticipants = reactiveEventUsers.values
          .where((ue) =>
              (event.centralized && ue.isOrganizer) ||
              ue.participation == ParticipationStatus.yes)
          .length;
      final isOrganizer =
          context.read<UsersEventsBloc>().state.isOrganizer(eventId);
      final invitedIds = <int>{
        for (var ue in reactiveEventUsers.values)
          if (!ue.isOrganizer) ue.userId
      };
      final organizersIds = <int>{
        for (var ue in reactiveEventUsers.values)
          if (ue.isOrganizer) ue.userId
      };
      final isLoading = context.select<EventsBloc, bool>(
          (bloc) => bloc.state.status == EventStatus.loading);
      return DraggableScrollableSheet(
        expand: false,
        builder: (context, scrollController) => Scaffold(
          primary: false,
          backgroundColor: Colors.transparent,
          body: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                  title: Text(
                      event.isGroup
                          ? loc.groupsNumMembers(numPeople)
                          : loc.invitedSheetTitle(numPeople, numParticipants),
                      style: Theme.of(context).textTheme.titleMedium),
                  trailing: Visibility(
                    visible: !(event.centralized &&
                            !isOrganizer &&
                            !event.guestsCanInvite ||
                        fromLink),
                    child: isLoading
                        ? const CircularProgressIndicator()
                        : IconButton(
                            icon: const Icon(Icons.person_add),
                            color: Theme.of(context).colorScheme.primary,
                            onPressed: () async {
                              final bloc = context.read<EventsBloc>();
                              final addOnly = event.centralized && !isOrganizer;
                              late final Set<int> selectedIds;
                              late final Set<int> excludedIds;
                              if (addOnly) {
                                selectedIds = <int>{};
                                excludedIds =
                                    Set.of(invitedIds).union(organizersIds);
                              } else {
                                selectedIds = Set.of(invitedIds);
                                excludedIds = organizersIds;
                              }
                              var newInvited = await Navigator.of(context).push(
                                  MaterialPageRoute(
                                      builder: (context) => UserSearch(
                                          title: loc.eventEditInvited,
                                          selectedIds: selectedIds,
                                          excludedIds: excludedIds)));
                              if (newInvited != null) {
                                bloc.add(EditUsers(
                                    eventId: eventId,
                                    usersIds: newInvited.union(excludedIds)));
                              }
                            }),
                  )),
              Expanded(
                child: GuestList(
                  isGroup: event.isGroup,
                  centralized: event.centralized,
                  contacts: contacts,
                  eventUsers: reactiveEventUsers,
                  controller: scrollController,
                ),
              )
            ],
          ),
        ),
      );
    });
  }
}
