import 'package:app/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'package:app/events/events.dart';
import 'package:app/media/media.dart';
import 'package:app/users/users.dart';
import 'package:app/users_events/users_events.dart';

class GroupsTab extends StatelessWidget {
  const GroupsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(localization.groupsTabTitle),
        actions: const [
          Padding(
              padding: EdgeInsets.only(right: 15), child: ProfilePageButton())
        ],
      ),
      body: Builder(builder: (context) {
        final groups = context
            .select<EventsBloc, List<Event>>((bloc) => bloc.state.groups);
        final userEvents = context.select<UsersEventsBloc, Map<int, UserEvent>>(
            (bloc) => bloc.state.userEvents);
        groups.removeWhere((g) => !userEvents.containsKey(g.id));

        if (groups.isEmpty) {
          return const Center(
              child: Padding(
                  padding: EdgeInsets.all(50),
                  child: ButtonsPlaceholder(isGroup: true)));
        }
        groups.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2),
                itemCount: groups.length,
                itemBuilder: (context, index) {
                  final group = groups[index];
                  final ue = userEvents[group.id];
                  return GroupCard(group: group, userEvent: ue!);
                }));
      }),
    );
  }
}

class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.group, this.userEvent});
  final Event group;
  final UserEvent? userEvent;

  @override
  Widget build(BuildContext context) {
    bool isUnread = false;
    if (userEvent != null) {
      isUnread = userEvent!.hideEvent != false &&
          context.select<EventsBloc, bool>((bloc) => bloc.state.isUnread(
              userEvent!.eventId, userEvent!.lastSeenInfo, userEvent!.userId));
    }
    return GestureDetector(
        onTap: () => openEvent(context, group.id),
        onDoubleTap: () => openEvent(context, group.id, initialTabIndex: 1),
        child: Card(
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                    width: 3,
                    color: isUnread
                        ? Theme.of(context).badgeTheme.backgroundColor!
                        : Colors.transparent)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Expanded(
                    child: ClipRRect(
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(20),
                          topRight: Radius.circular(20),
                        ),
                        child: group.coverMediaId == null
                            ? EventCoverWidget(eventId: group.id)
                            : BlocSelector<MediaBloc, MediaState, Media?>(
                                selector: (state) => state.getMediaWithId(
                                    eventId: group.id,
                                    mediaId: group.coverMediaId!),
                                builder: (state, cover) {
                                  final MediaVersion? version =
                                      cover?.thumbnail ??
                                          cover?.light ??
                                          cover?.original;
                                  return EventCoverWidget(
                                    eventId: group.id,
                                    imageUrl: version?.url,
                                    applyGradient: false,
                                  );
                                }))),
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: Stack(alignment: Alignment.center, children: [
                      // the stack is a trick for single- and double-line text to have the same height
                      const Text("\n\n"),
                      Text(
                        group.title,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium!
                            .copyWith(fontWeight: FontWeight.bold),
                      )
                    ])),
              ],
            )));
  }
}
