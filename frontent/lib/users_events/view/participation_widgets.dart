import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'package:app/events/events.dart';
import 'package:app/users_events/users_events.dart';

class ParticipationWidget extends StatelessWidget {
  const ParticipationWidget(
      {super.key,
      required this.isGroup,
      required this.centralized,
      required this.userEvent,
      this.useIcons = false});
  final bool isGroup;
  final bool centralized;
  final UserEvent userEvent;
  final bool useIcons;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final localization = AppLocalizations.of(context)!;
    late final String text;
    late final Color? textColor;
    late final Color? backgroundColor;
    late final Icon icon;
    if (userEvent.isOrganizer && centralized) {
      text = isGroup ? localization.groupsAdminLabel : localization.organizer;
      textColor = colors.onPrimary;
      backgroundColor = colors.primary;
      icon = Icon(Icons.edit, color: textColor);
    } else {
      if (isGroup) return const SizedBox.shrink();
      switch (userEvent.participation) {
        case ParticipationStatus.yes:
          text = localization.going;
          textColor = colors.onTertiaryContainer;
          backgroundColor = colors.tertiaryContainer;
          icon = Icon(Icons.check, color: textColor);
          break;
        case ParticipationStatus.no:
          text = localization.notGoing;
          textColor = colors.onErrorContainer;
          backgroundColor = colors.errorContainer;
          icon = Icon(Icons.close, color: textColor);
        case ParticipationStatus.maybe:
          text = localization.maybe;
          textColor = colors.onSecondaryContainer;
          backgroundColor = colors.secondaryContainer;
          icon = Icon(Icons.question_mark, color: textColor);
        case ParticipationStatus.initial:
          if (!useIcons) return const SizedBox.shrink();
          backgroundColor = Colors.transparent;
          icon = const Icon(Icons.reply);
      }
    }
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        decoration: BoxDecoration(
          shape: useIcons ? BoxShape.circle : BoxShape.rectangle,
          color: backgroundColor,
          borderRadius: useIcons ? null : BorderRadius.circular(4),
        ),
        child: useIcons
            ? icon
            : Text(text.toLowerCase(),
                style: theme.textTheme.labelSmall!.copyWith(color: textColor)));
  }
}

class ParticipationMenuButton extends StatelessWidget {
  const ParticipationMenuButton(
      {super.key, required this.eventId, this.contactId});
  final int eventId;

  /// Used in guest list to allow an organizer to set someone else's participation.
  final int? contactId;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return MenuAnchor(
        builder: (context, controller, child) {
          final participation =
              context.select<UsersEventsBloc, ParticipationStatus>((bloc) =>
                  bloc.state
                      .get(eventId, contactId: contactId)
                      ?.participation ??
                  ParticipationStatus.initial);
          late final Color backgroundColor;
          late final Color textColor;
          switch (participation) {
            case ParticipationStatus.initial:
              textColor = colors.surface;
              backgroundColor = colors.onSurface;
              break;
            case ParticipationStatus.yes:
              textColor = colors.onTertiaryContainer;
              backgroundColor = colors.tertiaryContainer;
              break;
            case ParticipationStatus.no:
              textColor = colors.onErrorContainer;
              backgroundColor = colors.errorContainer;
            case ParticipationStatus.maybe:
              textColor = colors.onSecondaryContainer;
              backgroundColor = colors.secondaryContainer;
          }
          return FilledButton(
              style: ButtonStyle(
                  shape: WidgetStatePropertyAll(RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10))),
                  foregroundColor: WidgetStatePropertyAll(textColor),
                  backgroundColor: WidgetStatePropertyAll(backgroundColor)),
              onPressed: () {
                if (controller.isOpen) {
                  controller.close();
                } else {
                  controller.open();
                }
              },
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(_getParticipationString(context, participation)),
                const Icon(Icons.arrow_drop_down)
              ]));
        },
        menuChildren: [
          ParticipationStatus.yes,
          ParticipationStatus.maybe,
          ParticipationStatus.no
        ]
            .map((p) => MenuItemButton(
                onPressed: () {
                  final coming = participationToBool(p);
                  final bloc = context.read<UsersEventsBloc>();
                  if (contactId != null) {
                    bloc.add(SetReply(
                        eventId: eventId,
                        otherUserId: contactId!,
                        coming: coming));
                  } else {
                    bloc.add(SetReply(eventId: eventId, coming: coming));
                  }
                },
                child: Text(_getParticipationString(context, p))))
            .toList());
  }

  String _getParticipationString(
      BuildContext context, ParticipationStatus participation) {
    final localization = AppLocalizations.of(context)!;
    switch (participation) {
      case ParticipationStatus.initial:
        return localization.participationInitial;
      case ParticipationStatus.yes:
        return localization.going;
      case ParticipationStatus.maybe:
        return localization.maybe;
      case ParticipationStatus.no:
        return localization.notGoing;
    }
  }
}

class HideIfNotReplied extends StatelessWidget {
  const HideIfNotReplied(
      {super.key, required this.eventId, required this.child});
  final int eventId;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isGroup = context.read<EventsBloc>().state.events[eventId]?.isGroup;
    if (isGroup == null) return const SizedBox.shrink();
    if (isGroup == true) return child;
    return BlocSelector<UsersEventsBloc, UsersEventsState, ParticipationStatus>(
        selector: (state) =>
            state.get(eventId)?.participation ?? ParticipationStatus.initial,
        builder: (context, participation) =>
            participation == ParticipationStatus.initial
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 60),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            AppLocalizations.of(context)!.rsvpToSee,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          const Padding(padding: EdgeInsets.only(top: 30)),
                          ParticipationMenuButton(eventId: eventId)
                        ],
                      ),
                    ),
                  )
                : child);
  }
}
