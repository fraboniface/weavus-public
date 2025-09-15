import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:app/events/events.dart';
import 'package:app/extensions.dart';
import 'package:app/media/media.dart';
import 'package:app/users/users.dart';
import 'package:app/users_events/users_events.dart';
import 'package:app/utils.dart';

class ButtonsPlaceholder extends StatelessWidget {
  const ButtonsPlaceholder(
      {super.key, this.isPast = false, this.isGroup = false});
  final bool isPast;
  final bool isGroup;

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          isGroup
              ? localization.groupsPlaceholder
              : isPast
                  ? localization.eventsPlaceholderPast
                  : localization.eventsPlaceholder,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        Padding(
            padding: const EdgeInsets.only(top: 50, bottom: 5),
            child: FilledButton.icon(
              onPressed: () {
                context.go(isGroup ? '/newgroup' : '/newevent');
              },
              label: Text(isGroup
                  ? localization.groupsCreateButtonLabel
                  : localization.eventCreateButtonLabel),
              icon: const Icon(Icons.add),
            )),
        FilledButton.icon(
          onPressed: () async {
            final navigator = Navigator.of(context);
            final data = await Clipboard.getData(Clipboard.kTextPlain);
            final text = data?.text;
            navigator.push(MaterialPageRoute(
                builder: (context) =>
                    LinkedEvent(publicId: text, fromClipboard: true)));
          },
          label: Text(localization.joinButtonLabel),
          icon: const Icon(Icons.link),
          style: ButtonStyle(
              backgroundColor: WidgetStatePropertyAll(
                  Theme.of(context).colorScheme.primaryContainer),
              foregroundColor: WidgetStatePropertyAll(
                  Theme.of(context).colorScheme.onPrimaryContainer)),
        )
      ],
    );
  }
}

class NoDateEventCard extends StatelessWidget {
  const NoDateEventCard(
      {super.key,
      required this.event,
      required this.userEvent,
      this.openWithPush = false});
  final Event event;
  final UserEvent userEvent;
  final bool openWithPush;

  @override
  Widget build(BuildContext context) {
    bool isUnread = event.isUnread(userEvent.lastSeenInfo, userEvent.userId);
    return GestureDetector(
        onTap: () => openEvent(context, event.id, usePush: openWithPush),
        onDoubleTap: () => openEvent(context, event.id,
            initialTabIndex: 1, usePush: openWithPush),
        child: Card(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                    width: 3,
                    color: isUnread
                        ? Theme.of(context).badgeTheme.backgroundColor!
                        : Colors.transparent)),
            child: Row(children: [
              Padding(
                  padding: const EdgeInsets.all(5),
                  child: EventLeadingWidget(
                    eventId: event.id,
                    radius: 20,
                  )),
              const Padding(padding: EdgeInsets.only(left: 5)),
              Expanded(
                  child: Text(
                event.title,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium!
                    .copyWith(fontWeight: FontWeight.bold),
              ))
            ])));
  }
}

class EventCard extends StatelessWidget {
  const EventCard(
      {super.key,
      required this.event,
      required this.userEvent,
      this.radius = 35,
      this.openWithPush = false});
  final Event event;
  final UserEvent userEvent;
  final double radius;

  /// Whether to use the push function of go_router instead of go.
  /// Used when the user clicks on the event from somewhere else than the home screen.
  /// E.g. declined invitations.
  final bool openWithPush;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toString();
    final formatWithYear = DateFormat.yMMMEd(locale);
    final formatNoYear = DateFormat.MMMEd(locale);
    final elements = <Widget>[];

    final now = DateTime.now();
    bool isToday = false;
    bool isOngoing = isToday ||
        (event.start != null &&
            event.end != null &&
            event.start!.isBefore(now) &&
            event.end!.isAfter(now));
    String? timeText;
    if (event.start != null) {
      isToday = event.start!.isSameDate(now);

      if (isToday) {
        if (event.allDay) {
          timeText = AppLocalizations.of(context)!.eventCardAllDay;
        } else {
          final time = TimeOfDay.fromDateTime(event.start!);
          timeText = time.to24hours();
        }
      } else {
        final format =
            now.year == event.start!.year ? formatNoYear : formatWithYear;
        if (event.end == null ||
            (event.end?.isSameDate(event.start!) ?? true)) {
          timeText = format.format(event.start!);
        } else {
          timeText =
              "${format.format(event.start!)} - ${format.format(event.end!)}";
        }
      }
    }
    if (timeText != null) {
      elements.add(Text(timeText));
    }
    elements.add(Text(
      event.title,
      overflow: TextOverflow.ellipsis,
      style: textTheme.bodyLarge!.copyWith(fontWeight: FontWeight.bold),
    ));

    final isUnread = !userEvent.hideEvent &&
        context.select<EventsBloc, bool>((bloc) => bloc.state.isUnread(
            userEvent.eventId, userEvent.lastSeenInfo, userEvent.userId));
    final mainCard = GestureDetector(
        onTap: () => openEvent(context, event.id, usePush: openWithPush),
        onDoubleTap: () => openEvent(context, event.id,
            initialTabIndex: 1, usePush: openWithPush),
        child: Card(
          margin: isToday ? EdgeInsets.zero : null,
          shape: StadiumBorder(
              side: BorderSide(
                  width: 3,
                  color: isUnread
                      ? Theme.of(context).badgeTheme.backgroundColor!
                      : Colors.transparent)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            EventLeadingWidget(
              eventId: event.id,
              radius: radius,
              topLeftPadding: 5,
            ),
            Expanded(
                child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: elements))),
            Padding(
                padding: const EdgeInsets.only(right: 10),
                child: ParticipationWidget(
                    isGroup: event.isGroup,
                    centralized: event.centralized,
                    userEvent: userEvent,
                    useIcons: true))
          ]),
        ));

    if (!isOngoing && !isToday) return mainCard;
    return Card(
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(radius))),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        mainCard,
        LocationTile(
          event.location,
          contentPadding: const EdgeInsets.symmetric(horizontal: 22),
        )
      ]),
    );
  }
}

class LocationTile extends StatelessWidget {
  const LocationTile(this.location,
      {super.key, this.contentPadding = EdgeInsets.zero});
  final String? location;
  final EdgeInsets contentPadding;

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    return ListTile(
      visualDensity: const VisualDensity(vertical: -4),
      contentPadding: contentPadding,
      leading: const Icon(Icons.location_on),
      iconColor: location?.isEmpty ?? true ? Colors.grey : null,
      textColor: location?.isEmpty ?? true ? Colors.grey : null,
      title: Text(location?.isNotEmpty ?? false
          ? location!
          : localization.locationNotDefined),
      onTap: location == null ? null : () => _openMaps(location!),
      onLongPress: location == null
          ? null
          : () async {
              await Clipboard.setData(ClipboardData(text: location!));
              showInfoSnackBar(localization.locationCopied, messenger);
            },
    );
  }

  Future<void> _openMaps(String query) async {
    query = Uri.encodeQueryComponent(query);
    late final String url;
    if (Platform.isAndroid) {
      url = 'https://www.google.com/maps/search/?api=1&query=$query';
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url));
      } else {
        throw 'Could not launch $url';
      }
    } else {
      url = 'comgooglemaps://?q=$query';
      String urlAppleMaps = 'https://maps.apple.com/?q=$query';
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url));
      } else if (await canLaunchUrl(Uri.parse(urlAppleMaps))) {
        await launchUrl(Uri.parse(urlAppleMaps));
      } else {
        throw 'Could not launch $url';
      }
    }
  }
}

class EventLeadingWidget extends StatelessWidget {
  const EventLeadingWidget({
    super.key,
    required this.eventId,
    this.radius = 24,
    this.topLeftPadding = 0,
  });
  final int eventId;
  final double radius;
  final double topLeftPadding;

  @override
  Widget build(BuildContext context) {
    return Builder(builder: (context) {
      if (eventId == 0) {
        return CircleAvatar(
            radius: radius,
            backgroundImage: const AssetImage('assets/icon.png'));
      }
      final int? coverMediaId = context.select<EventsBloc, int?>(
          (bloc) => bloc.state.events[eventId]?.coverMediaId);
      if (coverMediaId != null) {
        final media = context.select<MediaBloc, Media?>(
            (bloc) => bloc.state.galleries[eventId]?[coverMediaId]);
        final version = media?.thumbnail ?? media?.light ?? media?.original;
        if (version != null) {
          return CircleAvatar(
              radius: radius,
              backgroundImage: CachedNetworkImageProvider(version.url));
        }
      }
      final int? currentUserId = context.read<UsersBloc>().userId;
      final usersEvents = context.select<UsersEventsBloc, List<UserEvent>?>(
          (bloc) => bloc.state.usersEvents[eventId]?.values.toList());

      Widget defaultIcon =
          CircleAvatar(radius: radius, child: Icon(Icons.group, size: radius));

      if (usersEvents == null || usersEvents.isEmpty) {
        // in case of error, return a simple group icon
        return defaultIcon;
      }

      usersEvents.sort((a, b) {
        final c = boolCompareTo(b.isOrganizer, a.isOrganizer);
        if (c == 0) {
          return participationCompareTo(b.participation, a.participation);
        } else {
          return c;
        }
      });

      final usersIds = <int>[for (var ue in usersEvents) ue.userId];
      //final usersIds = context.select<UsersEventsBloc, List<int>?>(
      //    (bloc) => bloc.state.usersEvents[eventId]?.keys.toList());

      if (usersIds.length == 1) {
        return UserAvatar(usersIds.first, radius: radius);
      }
      final withoutCurrent = List.of(usersIds)
        ..removeWhere((userId) => userId == currentUserId);
      if (withoutCurrent.isEmpty) {
        //only the current user in it
        return UserAvatar(usersIds.first, radius: radius);
      }
      if (withoutCurrent.length == 1) {
        // if there is only one other person, return her avatar
        return UserAvatar(withoutCurrent.first, radius: radius);
      }
      final front = withoutCurrent.first;
      final back = (withoutCurrent..remove(front)).first;
      double size = radius * 0.7;
      return Stack(children: [
        SizedBox.square(dimension: 2 * radius),
        Positioned(
            left: topLeftPadding,
            top: topLeftPadding,
            child: UserAvatar(back, radius: size)),
        Positioned(right: 0, bottom: 0, child: UserAvatar(front, radius: size)),
      ]);
    });
  }
}

String getEventDatesString(
    {required BuildContext context,
    required DateTime? start,
    required DateTime? end,
    required bool allDay,
    bool inEdit = false}) {
  final localization = AppLocalizations.of(context)!;
  if (start == null) {
    if (inEdit) {
      return localization.eventEditDatesPlaceholder;
    } else {
      return localization.dateNotDefined;
    }
  }
  final locale = Localizations.localeOf(context).toString();
  final timeFormatter = DateFormat.Hm(locale);
  final dateFormatNoYear = DateFormat.MMMMEEEEd(locale);
  final dateFormatWithYear = DateFormat.yMMMMEEEEd(locale);
  final now = DateTime.now();
  if (end == null || start.isSameDate(end)) {
    late final String dateString;
    if (start.isSameDate(now)) {
      dateString = localization.today;
    } else if (start.isSameDate(now.add(const Duration(days: 1)))) {
      dateString = localization.tomorrow;
    } else if (start.year == now.year) {
      dateString = dateFormatNoYear.format(start);
    } else {
      dateString = dateFormatWithYear.format(start);
    }
    if (end == null) {
      if (allDay) return dateString;
      final timeString = timeFormatter.format(start);
      return localization.dateWithTime(dateString, timeString);
    } else if (allDay) {
      return dateString;
    } else {
      final startTimeString = timeFormatter.format(start);
      final endTimeString = timeFormatter.format(end);
      return "$dateString ${localization.timeRange(startTimeString, endTimeString)}";
    }
  } else {
    String startString;
    String endString;

    final thisYear = start.year == now.year;
    final sameYear = start.year == end.year;
    final printYear = !sameYear || !thisYear;
    final sameMonth = sameYear && start.month == end.month;

    if (sameMonth && allDay) {
      startString = DateFormat('EEEE d', locale).format(start);
      endString = thisYear
          ? dateFormatNoYear.format(end)
          : dateFormatWithYear.format(end);
      return localization.dateRange(startString, endString);
    }

    late final DateFormat dateFormat;
    if (printYear) {
      dateFormat = dateFormatWithYear;
    } else {
      dateFormat = dateFormatNoYear;
    }

    startString = dateFormat.format(start);
    if (!allDay) {
      startString =
          localization.dateWithTime(startString, timeFormatter.format(start));
    }
    endString = dateFormat.format(end);
    if (!allDay) {
      endString =
          localization.dateWithTime(endString, timeFormatter.format(end));
    }
    return localization.dateRange(startString, endString);
  }
}

class EventCoverWidget extends StatelessWidget {
  const EventCoverWidget(
      {super.key,
      this.eventId,
      this.imageUrl,
      this.localPath,
      this.height,
      this.addAvatars = true,
      this.applyGradient = true});
  final int? eventId;
  final String? imageUrl;
  final String? localPath;
  final double? height;
  final bool addAvatars;
  final bool applyGradient;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final widgetHeight = height ?? MediaQuery.of(context).size.width * 0.9;
    if (imageUrl != null || localPath != null) {
      final image = localPath != null
          ? Image.file(
              File(localPath!),
              fit: BoxFit.cover,
              height: widgetHeight,
              width: double.infinity,
            )
          : CachedNetworkImage(
              imageUrl: imageUrl!,
              fit: BoxFit.cover,
              height: widgetHeight,
              width: double.infinity,
            );
      if (!applyGradient) return image;
      return ShaderMask(
          shaderCallback: (rect) {
            return const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black, Colors.transparent],
                    stops: [0.4, 1])
                .createShader(Rect.fromLTRB(0, 0, rect.width, rect.height));
          },
          blendMode: BlendMode.dstIn,
          child: image);
    } else {
      return Stack(alignment: Alignment.center, children: [
        Container(
          height: widgetHeight,
          decoration: BoxDecoration(
            image: DecorationImage(
                scale: 7,
                repeat: ImageRepeat.repeat,
                image: AssetImage(colors.brightness == Brightness.dark
                    ? 'assets/icon_blanc.png'
                    : 'assets/icon_noir.png'),
                opacity: 0.1),
            gradient: applyGradient
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[colors.primaryContainer, colors.surface])
                : null,
          ),
        ),
        if (eventId != null && addAvatars)
          LayoutBuilder(builder: (context, constraints) {
            final screenSize = MediaQuery.of(context).size;
            final minDim = min(screenSize.width, screenSize.height);
            return EventLeadingWidget(
                eventId: eventId!,
                radius: min(
                    min(constraints.maxHeight, constraints.maxWidth) / 3,
                    minDim / 5));
          })
      ]);
    }
  }
}
