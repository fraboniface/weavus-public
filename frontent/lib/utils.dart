import 'package:flutter/material.dart';
import 'package:app_settings/app_settings.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:app/backend.dart';
import 'package:app/events/events.dart';
import 'package:app/users/users.dart';

int boolToInt(bool b) => b ? 1 : 0;

int nullableBoolToInt(bool? b) => b == true
    ? 1
    : b == false
        ? -1
        : 0;

int boolCompareTo(bool? a, bool? b) =>
    nullableBoolToInt(a).compareTo(nullableBoolToInt(b));

Color? getDisabledColor(BuildContext context) =>
    Theme.of(context).colorScheme.brightness == Brightness.dark
        ? Colors.grey[400]
        : Colors.grey[600];

/// Opens the event with id [eventId].
///
/// By default, it opens the info tab. Pass [initialTabIndex] to open the
/// corresponding tab instead (see [EventScreen]).
///
/// By default, it uses go, i.e. it replaces the current navigation stack.
/// Set [usePush] to true to instead push the new route on top of the current
/// navigation stack.
void openEvent(BuildContext context, int eventId,
    {int initialTabIndex = 0, bool usePush = false}) {
  final nav = usePush ? context.pushNamed : context.goNamed;
  nav('event',
      pathParameters: {'eventId': eventId.toString()},
      queryParameters: {'tab': initialTabIndex.toString()});
}

void openLink(String url) async {
  var uri = Uri.tryParse(url);
  if (uri == null) return;
  if (uri.host == deepLinksHost && uri.path.startsWith('/e/')) {
    uri = uri.replace(scheme: 'weavus');
  }
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    throw Exception('Could not launch $url');
  }
}

/// Gets a user's name from his or her [userId].
///
/// If [first] is false (default), the full name "Firstname Lastname" is returned.
/// If [first] is true, only the first name is returned.
///
/// If [userId] corresponds to the current user and [useYou] is true,
/// returns a string translating to "You".
///
/// If the user is not in the contacts, returns a localized string
/// translating to "Unknown User".
String getUserName(BuildContext context, int userId,
    {bool first = false, bool useYou = false}) {
  final usersState = context.read<UsersBloc>().state;
  final user = usersState.getUserWithId(userId);
  if (userId == usersState.currentUser?.id && useYou) {
    return AppLocalizations.of(context)!.you;
  }
  final String? name = first ? user?.firstname : user?.fullname;
  return name ?? AppLocalizations.of(context)!.unknown;
}

void showErrorSnackBar(
    String message, ScaffoldMessengerState messenger, ColorScheme colorScheme) {
  _showSnackBar(message, messenger,
      backgroundColor: colorScheme.error, textColor: colorScheme.onError);
}

void showSuccessSnackBar(
    String message, ScaffoldMessengerState messenger, ColorScheme colorScheme) {
  _showSnackBar(message, messenger,
      backgroundColor: colorScheme.tertiary,
      textColor: colorScheme.onTertiary,
      duration: const Duration(seconds: 2));
}

void showInfoSnackBar(String message, ScaffoldMessengerState messenger,
    {Duration duration = const Duration(seconds: 2)}) {
  _showSnackBar(message, messenger, duration: duration);
}

void _showSnackBar(String message, ScaffoldMessengerState messenger,
    {Color? backgroundColor,
    Color? textColor,
    Duration duration = const Duration(seconds: 4)}) {
  messenger.showSnackBar(SnackBar(
    content: Text(message, textAlign: TextAlign.center),
    backgroundColor: backgroundColor,
    duration: duration,
    behavior: SnackBarBehavior
        .fixed, // floating does not work with ExpandableFab in home
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10.0),
    ),
  ));
}

void openMediaPlatformExceptionDialog(
    {required BuildContext context, required bool useCamera}) async {
  final loc = AppLocalizations.of(context)!;
  bool? openSettings = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
            title: Text(loc.mediaPlatformExceptionDialogTitle),
            content: Text(useCamera
                ? loc.mediaPlatformExceptionDialogContentCamera
                : loc.mediaPlatformExceptionDialogContentGallery),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(loc.cancel)),
              TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(loc.mediaPlatformExceptionOpenSettings))
            ],
          ));
  if (openSettings == true) {
    AppSettings.openAppSettings();
  }
}
