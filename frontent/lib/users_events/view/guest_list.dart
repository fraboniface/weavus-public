import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'package:app/extensions.dart';
import 'package:app/users/users.dart';
import 'package:app/users_events/users_events.dart';
import 'package:app/utils.dart';

/// List of all users (organisers and invited) of the event correspoding to
/// the provided [eventUsers].
///
/// The order of users is the following:
/// - organizers
/// - confirmed participants
/// - undecided
/// - those who have not seen the invitation
/// - those who can't come
///
/// Each of those groups is sorted by the users' names.
///
/// Pass [controller] when using this widget in a scrollable widget such as
/// a [DraggableScrollableSheet].
class GuestList extends StatelessWidget {
  const GuestList(
      {super.key,
      required this.isGroup,
      required this.centralized,
      required this.contacts,
      required this.eventUsers,
      this.controller,
      this.onTap,
      this.currentUserFirst = false,
      this.selectedIds = const {},
      this.radius = 18});
  final bool isGroup;
  final bool centralized;
  final Set<User> contacts;
  final Map<int, UserEvent> eventUsers;
  final ScrollController? controller;
  final Function(int userId)? onTap;
  final double radius;

  /// Whether to list the current user first
  final bool currentUserFirst;
  final Set<int> selectedIds;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;

    late final List<User> organizers;
    late final Iterable<User> invited;
    if (centralized) {
      // show organizers before others
      organizers =
          contacts.where((u) => eventUsers[u.id]?.isOrganizer == true).toList();
      invited = contacts.where((u) => eventUsers[u.id]?.isOrganizer == false);
    } else {
      // only sort according to participation
      organizers = [];
      invited = contacts.where((u) => eventUsers.containsKey(u.id));
    }

    final invitedComing = invited
        .where(
            (u) => eventUsers[u.id]?.participation == ParticipationStatus.yes)
        .toList();
    final invitedMaybe = invited
        .where(
            (u) => eventUsers[u.id]?.participation == ParticipationStatus.maybe)
        .toList();
    final invitedNotReplied = invited
        .where((u) =>
            eventUsers[u.id]?.participation == ParticipationStatus.initial)
        .toList();
    final invitedNotComing = invited
        .where((u) => eventUsers[u.id]?.participation == ParticipationStatus.no)
        .toList();

    organizers.sort((a, b) => a.fullname.diacriticCompareTo(b.fullname));
    invitedComing.sort((a, b) => a.fullname.diacriticCompareTo(b.fullname));
    invitedMaybe.sort((a, b) => a.fullname.diacriticCompareTo(b.fullname));
    invitedNotReplied.sort((a, b) => a.fullname.diacriticCompareTo(b.fullname));
    invitedNotComing.sort((a, b) => a.fullname.diacriticCompareTo(b.fullname));

    List<User> toDisplay = organizers +
        invitedComing +
        invitedMaybe +
        invitedNotReplied +
        invitedNotComing;

    if (currentUserFirst) {
      final currentUserId = context.read<UsersBloc>().userId;
      final currentUser = toDisplay.firstWhere((u) => u.id == currentUserId);
      toDisplay.removeWhere((u) => u.id == currentUserId);
      toDisplay.insert(0, currentUser);
    }

    return ListView.builder(
      controller: controller,
      shrinkWrap: true,
      itemCount: toDisplay.length,
      itemBuilder: (context, index) {
        final user = toDisplay[index];
        final ue = eventUsers[user.id]!;
        final userTile = ListTile(
          visualDensity: const VisualDensity(vertical: -1),
          subtitleTextStyle: Theme.of(context)
              .textTheme
              .labelSmall!
              .copyWith(color: getDisabledColor(context)),
          selected: selectedIds.contains(user.id),
          leading: SizedBox.square(
              dimension: radius * 2,
              child: UserAvatar(user.id, radius: radius)),
          title: Text(user.fullname),
          subtitle: !centralized && ue.isOrganizer
              ? Text(isGroup ? loc.groupsAdminLabel : loc.organizer)
              : null,
          trailing: ParticipationWidget(
            isGroup: isGroup,
            centralized: centralized,
            userEvent: ue,
          ),
          onTap: onTap != null ? () => onTap!(user.id) : null,
        );

        if (onTap != null) return userTile;
        return ContactDetails(
            userId: user.id,
            eventId: eventUsers.values.first.eventId,
            child: userTile);
      },
    );
  }
}
