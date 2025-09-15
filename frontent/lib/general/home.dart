import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_expandable_fab/flutter_expandable_fab.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';

import 'package:app/auth/auth.dart';
import 'package:app/chats/chats.dart';
import 'package:app/notifications/notifications.dart';
import 'package:app/events/events.dart';
import 'package:app/media/media.dart';
import 'package:app/special_chat/special_chat.dart';
import 'package:app/users/users.dart';
import 'package:app/users_events/users_events.dart';

import 'welcome_screens.dart';

/// Main home page the user accesses to once authenticated.
///
/// Defines access to all general tabs and to the user's profile screen.
/// Also provides the main actions such as creating or joining an event.
///
/// Triggers a global pull when the app is resumed from a background state.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  final _fabKey = GlobalKey<ExpandableFabState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NotificationsService.setBadgeValue(0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.read<AuthBloc>().state.step ==
        AuthStep.authenticatedFirstTime) {
      WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
        Navigator.push(context,
            MaterialPageRoute(builder: (context) => const WelcomeScreens()));
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      context.read<AuthBloc>().add(GlobalSyncRequested());
      NotificationsService.dismissAllNotifications();
      NotificationsService.setBadgeValue(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
        extendBody: true,
        body: BlocBuilder<UsersBloc, UsersState>(
            builder: (context, state) => state.currentUser == null
                ? const Center(child: CircularProgressIndicator())
                : _getSelectedTab()),
        bottomNavigationBar: BottomNavigationBar(
          backgroundColor: colors.surface.withOpacity(0.9),
          selectedItemColor: colors.primary,
          type: BottomNavigationBarType.fixed, // mandatory with > 3 items
          items: <BottomNavigationBarItem>[
            BottomNavigationBarItem(
                icon: Builder(builder: (context) {
                  final userId =
                      context.select<UsersBloc, int?>((bloc) => bloc.userId);
                  int totalUnread = 0;
                  if (userId != null) {
                    final lastSeenMap =
                        context.select<UsersEventsBloc, Map<int, DateTime?>>(
                            (value) => {
                                  for (var entry
                                      in value.state.userEvents.entries)
                                    if (!entry.value.hideEvent)
                                      entry.key: entry.value.lastSeenInfo
                                });

                    for (var entry in lastSeenMap.entries) {
                      var event = context.select<EventsBloc, Event?>(
                          (bloc) => bloc.state.events[entry.key]);
                      if (event != null && !event.isGroup) {
                        if (event.isUnread(entry.value, userId)) {
                          totalUnread++;
                        }
                      }
                    }
                  }
                  return totalUnread > 0
                      ? Badge(
                          label: Text(totalUnread.toString()),
                          child: const Icon(Icons.calendar_month))
                      : const Icon(Icons.calendar_month);
                }),
                label: localization.eventsTab),
            BottomNavigationBarItem(
                label: localization.groupsTabTitle,
                icon: Builder(builder: (context) {
                  final userId =
                      context.select<UsersBloc, int?>((bloc) => bloc.userId);
                  int totalUnread = 0;
                  if (userId != null) {
                    final lastSeenMap =
                        context.select<UsersEventsBloc, Map<int, DateTime?>>(
                            (value) => {
                                  for (var entry
                                      in value.state.userEvents.entries)
                                    if (!entry.value.hideEvent)
                                      entry.key: entry.value.lastSeenInfo
                                });

                    for (var entry in lastSeenMap.entries) {
                      var event = context.select<EventsBloc, Event?>(
                          (bloc) => bloc.state.events[entry.key]);
                      if (event != null && event.isGroup) {
                        if (event.isUnread(entry.value, userId)) {
                          totalUnread++;
                        }
                      }
                    }
                  }
                  return totalUnread > 0
                      ? Badge(
                          label: Text(totalUnread.toString()),
                          child: const Icon(Icons.calendar_month))
                      : const Icon(Icons.group);
                })),
            BottomNavigationBarItem(
                icon: Builder(builder: (context) {
                  final userId =
                      context.select<UsersBloc, int?>((bloc) => bloc.userId);
                  int totalUnread = 0;
                  if (userId != null) {
                    totalUnread += context.select<SpecialChatBloc, int>(
                        (bloc) => bloc.state.unread);

                    final lastSeenMap =
                        context.select<UsersEventsBloc, Map<int, DateTime?>>(
                            (value) => {
                                  for (var entry
                                      in value.state.userEvents.entries)
                                    if (!entry.value.hideEvent)
                                      entry.key: entry.value.lastSeenChat
                                });

                    for (var entry in lastSeenMap.entries) {
                      totalUnread += context.select<ChatsBloc, int>((bloc) =>
                          bloc.state
                              .messagesSince(entry.key, entry.value, userId));
                    }
                  }

                  return totalUnread > 0
                      ? Badge(
                          label: Text(totalUnread.toString()),
                          child: const Icon(Icons.chat))
                      : const Icon(Icons.chat);
                }),
                label: localization.chatsTab),
            BottomNavigationBarItem(
                icon: const Icon(Icons.photo), label: localization.galleryTab),
          ],
          currentIndex: _selectedIndex,
          onTap: (int index) {
            setState(() {
              _selectedIndex = index;
            });
          },
        ),
        floatingActionButtonLocation: ExpandableFab.location,
        floatingActionButton: _selectedIndex == 0 || _selectedIndex == 1
            ? ExpandableFab(
                key: _fabKey,
                openButtonBuilder: RotateFloatingActionButtonBuilder(
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  child: const Icon(Icons.add),
                ),
                closeButtonBuilder: RotateFloatingActionButtonBuilder(
                    child: const Icon(Icons.close)),
                children: [
                  FloatingActionButton.extended(
                      heroTag: null,
                      backgroundColor: colors.primary,
                      foregroundColor: colors.onPrimary,
                      onPressed: () {
                        if (_selectedIndex == 0) {
                          context.go('/newevent');
                        } else if (_selectedIndex == 1) {
                          context.go('/newgroup');
                        }
                        _fabKey.currentState?.toggle();
                      },
                      icon: const Icon(Icons.add),
                      label: Text(_selectedIndex == 0
                          ? localization.eventCreateButtonLabel
                          : localization.groupsCreateButtonLabel)),
                  FloatingActionButton.extended(
                      heroTag: null,
                      onPressed: _joinEvent,
                      icon: const Icon(Icons.link),
                      label: Text(localization.joinButtonLabel))
                ],
              )
            : null);
  }

  Widget _getSelectedTab() {
    switch (_selectedIndex) {
      case 0:
        return const EventsTab();
      case 1:
        return const GroupsTab();
      case 2:
        return const ChatsList();
      case 3:
        return const GeneralGallery();
      default:
        return Center(
            child: Text(AppLocalizations.of(context)!.tabDoesNotExist));
    }
  }

  void _joinEvent() async {
    final navigator = Navigator.of(context);
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    _fabKey.currentState?.toggle();
    navigator.push(MaterialPageRoute(
        builder: (context) =>
            LinkedEvent(publicId: text, fromClipboard: true)));
  }
}
