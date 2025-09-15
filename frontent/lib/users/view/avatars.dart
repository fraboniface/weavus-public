import 'dart:math';

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:app/users/users.dart';

/// Avatar of the user with id [userId].
///
/// Shown as a CircleAvatar of radius [radius], with a 1px white border
/// for a better looking [AvatarsList].
///
/// If the user does not have a profile picture, his avatar is simply
/// his initials on a default-color background.
class UserAvatar extends StatelessWidget {
  const UserAvatar(this.userId, {super.key, this.radius = 15, this.passedUser});
  final int userId;
  final double radius;
  final User? passedUser;

  @override
  Widget build(BuildContext context) {
    const double borderRatio = 0.05; // ratio border thickness / radius
    if (userId == 0) {
      return CircleAvatar(
          backgroundImage: const AssetImage('assets/icon.png'), radius: radius);
    }
    User? user =
        passedUser ?? context.read<UsersBloc>().state.getUserWithId(userId);
    if (user == null) return const SizedBox.shrink();
    Widget? avatar;
    final defaultAvatar = CircleAvatar(
        radius: radius * (1 - borderRatio),
        child: Text('${user.firstname[0]}${user.lastname[0]}',
            style: TextStyle(fontSize: radius * (1 - borderRatio))));
    if (user.profilePicture != null) {
      avatar = CachedNetworkImage(
        imageUrl: user.profilePicture!,
        imageBuilder: (context, imageProvider) =>
            CircleAvatar(radius: radius, backgroundImage: imageProvider),
        placeholder: (context, url) => defaultAvatar,
        errorWidget: (context, url, error) => defaultAvatar,
      );
    }
    return CircleAvatar(
        backgroundColor: Colors.white,
        radius: radius,
        child: avatar ?? defaultAvatar);
  }
}

/// Overlapping list of [UserAvatar] with users with ids in [usersIds].
///
/// Avatars are stacked horizontally such that each avatar hides a portion
/// 2 - [spacingFactor] of his right neighbour.
///
/// No more than [maxDisplayed] avatars are shown, no matter the lenght of [usersIds].
///
/// Users who have set a profile picture appear first. The current user is not shown.
class AvatarsList extends StatelessWidget {
  const AvatarsList(
      {super.key,
      required this.usersIds,
      this.radius = 13,
      this.spacingFactor = 1.75,
      this.maxDisplayed = 7,
      this.keepCurrent = false,
      this.showExtraNumber = true});

  /// Ids of users whose avatar should be shown.
  /// Only the first [maxDisplayed] will actually appear.
  final Iterable<int> usersIds;

  /// Whether to display the avatar of the current user.
  final bool keepCurrent;

  /// Radius of the [UserAvatar], white border included.
  final double radius;

  /// Number of [radius] determinining the horizontal spacing between
  /// the left edge of two successive avatars. A value of 2 would
  /// correspond to perfectly adjacent avatars.
  final double spacingFactor;
  final int maxDisplayed;

  /// Whether to show the text +N people when [usersIds.length] > [maxDisplayed].
  final bool showExtraNumber;

  @override
  Widget build(BuildContext context) {
    final sortedUsers = _getUsersWithPicFirst(context, usersIds);
    final currentUserId = context.read<UsersBloc>().state.currentUser?.id;
    if (!keepCurrent) {
      sortedUsers.removeWhere((u) => u.id == currentUserId);
    }
    final int numDisplayed = min(sortedUsers.length, maxDisplayed);
    final double width =
        2 * radius + (numDisplayed - 1) * radius * spacingFactor;
    final avatarsList = SizedBox(
        height: 2 * radius,
        width: width,
        child: Stack(
            children: List.generate(numDisplayed, (index) {
          final user = sortedUsers[numDisplayed - 1 - index];
          return Positioned(
              left: width - 2 * radius - index * radius * spacingFactor,
              child: UserAvatar(user.id, radius: radius, passedUser: user));
        })));

    if (usersIds.length <= maxDisplayed || !showExtraNumber) {
      return avatarsList;
    } else {
      return Row(children: [
        avatarsList,
        Text("\t+ ${usersIds.length - maxDisplayed}")
      ]);
    }
  }

  List<User> _getUsersWithPicFirst(
      BuildContext context, Iterable<int> usersIds) {
    final users =
        context.read<UsersBloc>().state.getUsersFromIds(usersIds).toList();
    users.sort((a, b) {
      bool aHasPic = a.profilePicture?.isNotEmpty == true;
      bool bHasPic = b.profilePicture?.isNotEmpty == true;
      if (aHasPic && !bHasPic) {
        return -1;
      } else if (bHasPic && !aHasPic) {
        return 1;
      } else {
        return 0;
      }
    });
    return users;
  }
}
