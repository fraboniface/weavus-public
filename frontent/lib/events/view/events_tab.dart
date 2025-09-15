import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:intl/intl.dart';

import 'package:app/events/events.dart';
import 'package:app/users/users.dart';
import 'package:app/users_events/users_events.dart';

class EventsTab extends StatefulWidget {
  const EventsTab({super.key});

  @override
  State<EventsTab> createState() => _EventsTabState();
}

class _EventsTabState extends State<EventsTab> {
  bool _showPast = false;

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toString();
    final dateFormat = DateFormat.yMMMM(locale);
    return Scaffold(
        appBar: AppBar(
            automaticallyImplyLeading: false,
            title: Text(localization.eventsTab),
            actions: const [
              Padding(
                  padding: EdgeInsets.only(right: 15),
                  child: ProfilePageButton())
            ]),
        body: Builder(builder: (context) {
          final eventsState = context.watch<EventsBloc>().state;
          final userEvents =
              context.select<UsersEventsBloc, Map<int, UserEvent>>(
                  (bloc) => bloc.state.userEvents);

          var slivers = <Widget>[
            SliverPadding(
                padding:
                    const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      ChipWithBadge(
                        label: localization.upcomingEvents,
                        selected: !_showPast,
                        past: false,
                        onSelected: (value) {
                          setState(() {
                            _showPast = false;
                          });
                        },
                      ),
                      const Padding(padding: EdgeInsets.all(5)),
                      ChipWithBadge(
                        label: localization.pastEvents,
                        selected: _showPast,
                        past: true,
                        onSelected: (value) {
                          setState(() {
                            _showPast = true;
                          });
                        },
                      )
                    ],
                  ),
                ))
          ];

          if (_showPast) {
            final pastEvents = eventsState.pastEvents;
            pastEvents.removeWhere((e) => userEvents[e.id]?.hideEvent ?? true);

            if (pastEvents.isEmpty) {
              slivers.add(const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                      child: Padding(
                          padding: EdgeInsets.fromLTRB(50, 50, 50, 100),
                          child: ButtonsPlaceholder(isPast: true)))));
              return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: CustomScrollView(slivers: slivers));
            }

            slivers.add(
              getEventsByMonthSliverList(
                  events: pastEvents,
                  userEvents: userEvents,
                  dateFormat: dateFormat,
                  reverse: true),
            );
          } else {
            List<Event> todayAndOngoing = eventsState.todayAndOngoingEvents;
            todayAndOngoing
                .removeWhere((e) => userEvents[e.id]?.hideEvent ?? true);

            List<Event> soon = eventsState.getSoonEvents();
            soon.removeWhere((e) => userEvents[e.id]?.hideEvent ?? true);

            List<Event> noDates = eventsState.unscheduledEvents;
            noDates.removeWhere((e) => userEvents[e.id]?.hideEvent ?? true);

            List<Event> futureEvents = eventsState.futureEventsWithDate
                .where((e) => !soon.contains(e) && !todayAndOngoing.contains(e))
                .toList();
            futureEvents
                .removeWhere((e) => userEvents[e.id]?.hideEvent ?? true);

            if (todayAndOngoing.isEmpty &&
                soon.isEmpty &&
                noDates.isEmpty &&
                futureEvents.isEmpty) {
              slivers.add(const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                      child: Padding(
                          padding: EdgeInsets.fromLTRB(50, 50, 50, 100),
                          child: ButtonsPlaceholder()))));
              return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: CustomScrollView(slivers: slivers));
            }

            const divider = SliverToBoxAdapter(
                child: Divider(
                    height: 50, indent: 30, endIndent: 30, thickness: 0.1));

            if (todayAndOngoing.isNotEmpty) {
              slivers += [
                SliverToBoxAdapter(
                    child: Padding(
                        padding: const EdgeInsets.only(left: 10, bottom: 10),
                        child: Text(
                          localization.today,
                          style: Theme.of(context).textTheme.titleLarge,
                        ))),
                SliverList.builder(
                    itemCount: todayAndOngoing.length,
                    itemBuilder: (context, index) {
                      final event = todayAndOngoing[index];
                      UserEvent? ue = userEvents[event.id];
                      if (ue == null) return const SizedBox.shrink();
                      return EventCard(event: event, userEvent: ue);
                    }),
                divider,
              ];
            }
            if (noDates.isNotEmpty) {
              slivers += [
                SliverToBoxAdapter(
                    child: Padding(
                        padding: const EdgeInsets.only(left: 10),
                        child: Text(
                          localization.eventsNoDateSectionTitle,
                          style: Theme.of(context).textTheme.titleMedium,
                        ))),
                SliverToBoxAdapter(
                    child: Padding(
                        padding:
                            const EdgeInsets.only(left: 5, right: 5, top: 5),
                        child: ConstrainedBox(
                            constraints: BoxConstraints(
                                maxHeight:
                                    MediaQuery.of(context).size.height / 6),
                            child: NoDatesEventsGrid(
                                events: noDates, userEvents: userEvents))))
              ];
            }
            if (noDates.isNotEmpty && soon.isNotEmpty) {
              slivers.add(divider);
            }
            if (soon.isNotEmpty) {
              slivers += [
                SliverToBoxAdapter(
                    child: Padding(
                        padding: const EdgeInsets.only(left: 10, bottom: 10),
                        child: Text(
                          localization.eventsSoonSectionTitle,
                          style: Theme.of(context).textTheme.titleLarge,
                        ))),
                SliverList.builder(
                    itemCount: soon.length,
                    itemBuilder: (context, index) {
                      final event = soon[index];
                      UserEvent? ue = userEvents[event.id];
                      if (ue == null) return const SizedBox.shrink();
                      return EventCard(event: event, userEvent: ue);
                    }),
                divider
              ];
            }
            if (futureEvents.isNotEmpty) {
              slivers.add(getEventsByMonthSliverList(
                events: futureEvents,
                userEvents: userEvents,
                dateFormat: dateFormat,
              ));
            }
          }

          slivers.add(const SliverPadding(
              padding:
                  EdgeInsets.only(bottom: kBottomNavigationBarHeight * 3)));

          return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: CustomScrollView(slivers: slivers));
        }));
  }
}

class ChipWithBadge extends StatelessWidget {
  const ChipWithBadge(
      {super.key,
      required this.label,
      required this.selected,
      required this.onSelected,
      required this.past});

  final String label;
  final bool selected;
  final void Function(bool) onSelected;

  /// Whether to look at past or future events to compute unread notifications
  final bool past;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final disabledColor = colors.brightness == Brightness.dark
        ? Colors.grey[700]
        : Colors.grey[300];
    return Builder(builder: (context) {
      final eventsState = context.watch<EventsBloc>().state;
      final userEvents = context.select<UsersEventsBloc, Map<int, UserEvent>>(
          (value) => value.state.userEvents);

      final events =
          past ? eventsState.pastEvents : eventsState.allFutureEvents;

      final chip = ChoiceChip(
        label: Text(label),
        labelStyle:
            TextStyle(color: selected ? colors.onPrimary : colors.onSurface),
        showCheckmark: false,
        shape: const StadiumBorder(),
        side: BorderSide.none,
        color:
            WidgetStatePropertyAll(selected ? colors.primary : disabledColor),
        selected: selected,
        onSelected: onSelected,
      );

      int count = 0;
      UserEvent? ue;
      for (var event in events) {
        ue = userEvents[event.id];
        if (ue != null && ue.hideEvent == false) {
          if (eventsState.isUnread(ue.eventId, ue.lastSeenInfo, ue.userId)) {
            count++;
          }
        }
      }
      if (count == 0) return chip;
      return Badge(
          offset: const Offset(4, 0),
          label: Text(count.toString()),
          child: chip);
    });
  }
}

class NoDatesEventsGrid extends StatelessWidget {
  const NoDatesEventsGrid(
      {super.key,
      required this.events,
      required this.userEvents,
      this.openWithPush = false});
  final List<Event> events;
  final Map<int, UserEvent> userEvents;
  final bool openWithPush;

  @override
  Widget build(BuildContext context) {
    if (events.length == 1) {
      return Row(children: [
        Expanded(
            child: NoDateEventCard(
          event: events[0],
          userEvent: userEvents[events[0].id]!,
          openWithPush: openWithPush,
        )),
        const Spacer()
      ]);
    } else if (events.length == 2) {
      return Row(children: [
        Expanded(
            child: NoDateEventCard(
          event: events[0],
          userEvent: userEvents[events[0].id]!,
          openWithPush: openWithPush,
        )),
        Expanded(
            child: NoDateEventCard(
          event: events[1],
          userEvent: userEvents[events[1].id]!,
          openWithPush: openWithPush,
        ))
      ]);
    }
    return GridView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: events.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2, childAspectRatio: 0.4),
        itemBuilder: (context, index) => NoDateEventCard(
              event: events[index],
              userEvent: userEvents[events[index].id]!,
              openWithPush: openWithPush,
            ));
  }
}

SliverList getEventsByMonthSliverList(
    {required List<Event> events,
    required Map<int, UserEvent> userEvents,
    required DateFormat dateFormat,
    bool reverse = false,
    bool openWithPush = false}) {
  final eventsGroups = _groupEventsByMonth(events, reverse: reverse);

  return SliverList.separated(
      // We use length + 1 and then return an empty widget for index 0
      // so that each group has its title.
      // SliverList.separated creates N - 1 separators.
      itemCount: eventsGroups.length + 1,
      separatorBuilder: (context, index) => Padding(
          padding:
              EdgeInsets.only(left: 10, top: index == 0 ? 0 : 15, bottom: 5),
          child: Text(
            dateFormat.format(eventsGroups.keys.toList()[index]),
            style: Theme.of(context).textTheme.titleMedium,
          )),
      itemBuilder: (BuildContext context, int index) {
        if (index == 0) return const SizedBox.shrink();
        return Column(
            mainAxisSize: MainAxisSize.min,
            children: eventsGroups.values.toList()[index - 1].map((e) {
              UserEvent ue = userEvents[e.id]!;
              return EventCard(
                  event: e, userEvent: ue, openWithPush: openWithPush);
            }).toList());
      });
}

Map<DateTime, List<Event>> _groupEventsByMonth(List<Event> events,
    {bool reverse = false}) {
  Map<DateTime, List<Event>> groups = {};
  final eventsList =
      events.where((event) => event.hasDate && !event.isGroup).toList();
  if (reverse) {
    eventsList.sort((a, b) => (b.end ?? b.start!).compareTo(a.end ?? a.start!));
  } else {
    eventsList.sort((a, b) => a.start!.compareTo(b.start!));
  }
  for (var e in eventsList) {
    final groupKey = reverse && e.end != null
        ? DateTime(e.end!.year, e.end!.month)
        : DateTime(e.start!.year, e.start!.month);
    groups.update(groupKey, (monthEvents) => monthEvents..add(e),
        ifAbsent: () => [e]);
  }
  return groups;
}
