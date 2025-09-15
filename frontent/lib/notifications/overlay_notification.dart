import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:app/events/events.dart';
import 'package:app/main.dart';
import 'package:app/utils.dart';

class OverlayNotification extends StatelessWidget {
  const OverlayNotification(
      {super.key,
      required this.eventId,
      required this.title,
      required this.body,
      this.tabIndex});
  final int eventId;
  final String title;
  final String body;
  final int? tabIndex;

  @override
  Widget build(BuildContext context) {
    Route? currentRoute;
    navigatorKey.currentState?.popUntil((route) {
      currentRoute = route;
      return true;
    });
    final routeName = currentRoute?.settings.name;

    // this doesn't work perfectly as args['tab'] will correspond to the initial
    // tab the event was opened with instead of the current tab
    if (routeName == 'event') {
      final args = currentRoute!.settings.arguments as Map;
      if (args['eventId'] == eventId.toString() &&
          args['tab'] == tabIndex?.toString()) {
        return const SizedBox.shrink();
      }
    } else if (routeName == '/special-chat' && eventId == 0) {
      return const SizedBox.shrink();
    }

    final realContext = navigatorKey.currentContext;
    return SafeArea(
        child: Card(
            child: ListTile(
                title: Text(title),
                subtitle: Text(body),
                leading: EventLeadingWidget(eventId: eventId),
                onTap: () {
                  if (realContext != null) {
                    if (tabIndex != null) {
                      openEvent(realContext, eventId,
                          initialTabIndex: tabIndex!);
                    } else if (eventId == 0) {
                      context.go('/special-chat');
                    }
                  }
                })));
  }
}
