import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:intl/intl.dart';

import 'package:app/events/events.dart';
import 'package:app/users_events/users_events.dart';

class HiddenEventsList extends StatelessWidget {
  const HiddenEventsList({super.key});

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final dateFormat = DateFormat.yMMMM(locale);
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
        appBar: AppBar(title: Text(loc.hiddenEvents)),
        body: Builder(builder: (context) {
          final List<int> hiddenEventsIds =
              context.select<UsersEventsBloc, List<int>>((value) => value
                  .state.userEvents.values
                  .where((ue) => ue.hideEvent)
                  .map((e) => e.eventId)
                  .toList());
          final List<Event> hiddenEvents =
              context.select<EventsBloc, List<Event>>((value) => value
                  .state.events.values
                  .where((event) => hiddenEventsIds.contains(event.id))
                  .toList());

          final List<Event> noDateEvents =
              hiddenEvents.where((e) => !e.hasDate).toList();
          hiddenEvents.removeWhere((e) => !e.hasDate);
          hiddenEvents.sort((a, b) => a.start!.compareTo(b.start!));

          if (hiddenEvents.isEmpty && noDateEvents.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(50),
                child: Text(
                  loc.eventsPlaceholderHidden,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            );
          }

          final userEvents =
              context.select<UsersEventsBloc, Map<int, UserEvent>>(
                  (value) => value.state.userEvents);
          return CustomScrollView(slivers: [
            const SliverPadding(padding: EdgeInsets.all(10)),
            if (noDateEvents.isNotEmpty)
              SliverToBoxAdapter(
                  child: Padding(
                      padding: const EdgeInsets.only(left: 10),
                      child: Text(
                        loc.eventsNoDateSectionTitle,
                        style: Theme.of(context).textTheme.titleMedium,
                      ))),
            if (noDateEvents.isNotEmpty)
              SliverToBoxAdapter(
                  child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: NoDatesEventsGrid(
                          events: noDateEvents,
                          userEvents: userEvents,
                          openWithPush: true))),
            if (noDateEvents.isNotEmpty)
              const SliverToBoxAdapter(
                  child: Divider(
                      height: 50, indent: 30, endIndent: 30, thickness: 0.1)),
            getEventsByMonthSliverList(
                events: hiddenEvents,
                userEvents: userEvents,
                dateFormat: dateFormat,
                reverse: true,
                openWithPush: true)
          ]);
        }));
  }
}
