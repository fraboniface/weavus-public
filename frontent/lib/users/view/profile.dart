import 'package:flutter/material.dart';
import 'package:currency_picker/currency_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:app/auth/auth.dart';
import 'package:app/events/events.dart';
import 'package:app/expenses/expenses.dart';
import 'package:app/general/wrappers.dart';
import 'package:app/media/media.dart';
import 'package:app/notifications/notifications.dart';
import 'package:app/users/users.dart';
import 'package:app/utils.dart';

/// Widget holding the user's profile page.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final localization = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    const padding = Padding(padding: EdgeInsets.all(10));
    return MultiBlocListener(
        listeners: [
          BlocListener<AuthBloc, AuthState>(
              listenWhen: (previous, current) =>
                  previous.authenticated != current.authenticated,
              listener: (context, state) {
                if (state.authenticated == false) {
                  showInfoSnackBar(localization.loggedOutMessage, messenger);
                  Navigator.popUntil(context, ModalRoute.withName('/'));
                }
              }),
          BlocListener<UsersBloc, UsersState>(
            listenWhen: (previous, current) =>
                previous.status != current.status,
            listener: (context, state) {
              switch (state.status) {
                case UserStatus.accountDeleteFailed:
                  showErrorSnackBar(
                      localization.deleteAccountFailed, messenger, colors);
                  break;
                case UserStatus.accountDeleted:
                  context.read<AuthBloc>().add(LogoutAfterAccountDeleted());
                  showSuccessSnackBar(
                      localization.accountDeleted, messenger, colors);
                  break;
                default:
              }
            },
          ),
        ],
        child: context.read<UsersBloc>().state.currentUser == null
            ? const SizedBox.shrink()
            : ColorSwap(
                child: Scaffold(
                    appBar: AppBar(title: Text(localization.profile)),
                    body: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      child: ListView(children: <Widget>[
                        const Padding(
                            padding: EdgeInsets.symmetric(vertical: 50.0),
                            child: Center(child: ProfilePictureEdit())),
                        Text(localization.profile,
                            style: Theme.of(context).textTheme.titleMedium),
                        SettingsTile(
                            leading: const Icon(Icons.person),
                            title: localization.personalInfo,
                            onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) =>
                                        const PersonalInfo()))),
                        SettingsTile(
                            leading: const Icon(Icons.people),
                            title: localization.contacts,
                            onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) =>
                                        const ContactsList()))),
                        SettingsTile(
                            leading: const Icon(Icons.visibility_off),
                            title: localization.hiddenEvents,
                            onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) =>
                                        const HiddenEventsList()))),
                        padding,
                        Text(localization.preferences,
                            style: Theme.of(context).textTheme.titleMedium),
                        SettingsTile(
                            leading: const Icon(Icons.dark_mode),
                            title: localization.profileThemeModeTileLabel,
                            onTap: () => showDialog(
                                context: context,
                                builder: (context) => const ThemeDialog())),
                        const NotificationsTile(),
                        const CurrencyTile(),
                        padding,
                        Text(localization.more,
                            style: Theme.of(context).textTheme.titleMedium),
                        SettingsTile(
                            leading: const Icon(Icons.open_in_new_rounded),
                            title: localization.faqButtonLabel,
                            onTap: () =>
                                launchUrl(Uri.parse(localization.faqUrl))),
                        SettingsTile(
                            leading: const Icon(Icons.open_in_new_rounded),
                            title: localization.termsLinkTitle,
                            onTap: () => launchUrl(
                                Uri.parse(localization.termsLinkUrl))),
                        SettingsTile(
                            leading: const Icon(Icons.open_in_new_rounded),
                            title: localization.privacyLinkTitle,
                            onTap: () => launchUrl(
                                Uri.parse(localization.privacyLinkUrl))),
                        ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.logout),
                            title: Text(localization.logout),
                            onTap: () => showDialog(
                                context: context,
                                builder: (dialogContext) =>
                                    const LogoutDialog())),
                        ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.person_off),
                            title: Text(localization.deleteMyAccount),
                            onTap: () => showDialog(
                                context: context,
                                builder: (dialogContext) =>
                                    const DeleteAccountDialog())),
                        padding,
                        const Center(child: VersionBuildNumbers()),
                        padding
                      ]),
                    ))));
  }
}

class SettingsTile extends StatelessWidget {
  const SettingsTile(
      {super.key,
      required this.title,
      required this.leading,
      required this.onTap});
  final String title;
  final Widget leading;
  final Function() onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: leading,
        title: Text(title),
        trailing: const Icon(Icons.keyboard_arrow_right),
        onTap: onTap);
  }
}

class ThemeDialog extends StatelessWidget {
  const ThemeDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<UsersBloc>();
    final localization = AppLocalizations.of(context)!;
    return BlocSelector<UsersBloc, UsersState, ThemeMode>(
        selector: (state) => state.themeMode,
        builder: (context, themeMode) => ColorSwap(
                child: AlertDialog(
              title: Text(localization.profileThemeModeDialogTitle),
              actions: [
                RadioListTile(
                    title: Text(localization.profileThemeModeSystem),
                    value: ThemeMode.system,
                    groupValue: themeMode,
                    onChanged: (v) => bloc.add(SetThemeMode(v!))),
                RadioListTile(
                    title: Text(localization.profileThemeModeLight),
                    value: ThemeMode.light,
                    groupValue: themeMode,
                    onChanged: (v) => bloc.add(SetThemeMode(v!))),
                RadioListTile(
                    title: Text(localization.profileThemeModeDark),
                    value: ThemeMode.dark,
                    groupValue: themeMode,
                    onChanged: (v) => bloc.add(SetThemeMode(v!))),
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(localization.close))
              ],
            )));
  }
}

class CurrencyTile extends StatelessWidget {
  const CurrencyTile({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return BlocSelector<UsersBloc, UsersState, String>(
      selector: (state) => state.currentUser?.preferredCurrency ?? 'EUR',
      builder: (context, currencyCode) {
        final currency = CurrencyService().findByCode(currencyCode)!;
        final flag = CurrencyUtils.currencyToEmoji(currency);
        return ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(getCurrencyIcon(currencyCode)),
            title: Text(loc.profilePreferredCurrency),
            trailing: TextButton(
                onPressed: () {
                  showCurrencyPicker(
                      context: context,
                      theme: CurrencyPickerThemeData(
                          inputDecoration: InputDecoration(
                              icon: const Icon(Icons.search),
                              hintText: loc.expenseCurrencySearchHint),
                          bottomSheetHeight:
                              MediaQuery.of(context).size.height * 0.8),
                      onSelect: (Currency value) {
                        context
                            .read<UsersBloc>()
                            .add(SetPreferredCurrency(value.code));
                      });
                },
                child: Text("$flag  $currencyCode",
                    style: TextStyle(
                        fontSize:
                            Theme.of(context).textTheme.bodyLarge?.fontSize))));
      },
    );
  }
}

class NotificationsTile extends StatefulWidget {
  const NotificationsTile({super.key});

  @override
  State<NotificationsTile> createState() => _NotificationsTileState();
}

class _NotificationsTileState extends State<NotificationsTile> {
  late Future<bool> _allowedFuture;

  @override
  void initState() {
    super.initState();
    _allowedFuture = NotificationsService.isNotificationAllowed();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final loc = AppLocalizations.of(context)!;
    return FutureBuilder(
        future: _allowedFuture,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const SizedBox.shrink();
          }
          final bool allowed = snapshot.data!;
          return ListTile(
            contentPadding: EdgeInsets.zero,
            titleTextStyle: Theme.of(context)
                .textTheme
                .bodyLarge!
                .copyWith(color: allowed ? colors.tertiary : colors.error),
            leading:
                Icon(allowed ? Icons.notifications : Icons.notifications_off),
            title: Text(allowed
                ? loc.profileNotificationsAllowed
                : loc.profileNotificationsNotAllowed),
            trailing: TextButton(
                onPressed: () async {
                  if (!allowed) {
                    await NotificationsService.requestPermission();
                  } else {
                    await NotificationsService.openSettings();
                  }
                  setState(() {
                    _allowedFuture =
                        NotificationsService.isNotificationAllowed();
                  });
                },
                child: Text(loc.settings)),
          );
        });
  }
}

class VersionBuildNumbers extends StatelessWidget {
  const VersionBuildNumbers({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
        future: PackageInfo.fromPlatform(),
        builder: (context, snapshot) => snapshot.hasData
            ? Text(
                'Version ${snapshot.data!.version} (${snapshot.data!.buildNumber})',
                style: TextStyle(color: Theme.of(context).disabledColor))
            : const SizedBox.shrink());
  }
}

class ProfilePictureEdit extends StatelessWidget {
  const ProfilePictureEdit({super.key});

  @override
  Widget build(BuildContext context) {
    final diameter = MediaQuery.of(context).size.width / 2;
    return InkWell(
        onTap: () => showDialog(
            context: context,
            builder: (BuildContext context) => const ProfilePictureDialog()),
        child: Stack(alignment: Alignment.bottomRight, children: [
          BlocBuilder<UsersBloc, UsersState>(
              builder: (context, state) => state.currentUser == null
                  ? const CircleAvatar(radius: 100, child: Icon(Icons.person))
                  : state.status == UserStatus.loading
                      ? SizedBox(
                          height: diameter,
                          width: diameter,
                          child: const CircularProgressIndicator())
                      : UserAvatar(state.currentUser!.id,
                          radius: diameter / 2)),
          const Icon(Icons.edit, size: 30)
        ]));
  }
}

/// Dialog allowing the user to:
/// - set a profile picture with a SimpleDialog if there is none;
/// - delete or change the profile picture with an AlertDialog if there is one.
///
/// Shown when the user clicks on his or her avatar.
/// Also in the first introduction screen, if the user presses the button to add a picture.
class ProfilePictureDialog extends StatelessWidget {
  const ProfilePictureDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    final user = context.read<UsersBloc>().state.currentUser;
    if (user == null) {
      Navigator.pop(context);
    }
    return user!.profilePicture == null
        ? SimpleDialog(
            title: Text(localization.profilePicture),
            children: <Widget>[
                SimpleDialogOption(
                    onPressed: () async =>
                        _pickImage(context, fromCamera: false),
                    child: Text(localization.profilePictureGallery)),
                SimpleDialogOption(
                    onPressed: () async =>
                        _pickImage(context, fromCamera: true),
                    child: Text(localization.profilePictureCamera))
              ])
        : Dialog(
            child: Stack(alignment: Alignment.bottomCenter, children: [
            CachedNetworkImage(imageUrl: user.profilePicture!),
            ColoredBox(
                color: Theme.of(context).colorScheme.surface.withOpacity(0.6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    TextButton(
                      onPressed: () {
                        context.read<UsersBloc>().add(ProfilePictureDeleted());
                        Navigator.of(context).pop();
                      },
                      child: Text(
                        localization.delete,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                    TextButton(
                      onPressed: () async =>
                          _pickImage(context, fromCamera: false),
                      child: Text(
                        localization.change,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    )
                  ],
                ))
          ]));
  }

  void _pickImage(BuildContext context, {bool fromCamera = false}) async {
    final navigator = Navigator.of(context);
    final userBloc = context.read<UsersBloc>();
    final image = await pickImage(fromCamera: fromCamera, frontCamera: true);
    if (image != null) {
      CroppedFile? croppedFile = await ImageCropper().cropImage(
          sourcePath: image.path,
          aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1));
      if (croppedFile != null) {
        final XFile? compressedFile =
            await compressImage(croppedFile.path, compressQuality: 40);
        if (compressedFile != null) {
          final file = XFile(compressedFile.path);
          userBloc.add(ChangeProfilePicture(file));
          navigator.pop(true);
          return;
        }
      }
    }
    navigator.pop(false);
  }
}

/// AlertDialog shown when the user presses the logout button.
/// Informs the user that logging out will break the synchronisation
/// between app events and their representation in the device calendar.
class LogoutDialog extends StatelessWidget {
  const LogoutDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;

    return AlertDialog(
      title: Text(localization.logoutDialogTitle),
      content: Text(localization.logoutDialogContent),
      actions: [
        TextButton(
            style: ButtonStyle(
                foregroundColor: WidgetStatePropertyAll(
                    Theme.of(context).colorScheme.onSurface)),
            onPressed: () => Navigator.pop(context),
            child: Text(localization.cancel)),
        TextButton(
            style: ButtonStyle(
                foregroundColor: WidgetStatePropertyAll(
                    Theme.of(context).colorScheme.error)),
            onPressed: () => context.read<AuthBloc>().add(LogoutRequested()),
            child: Text(localization.logoutDialogConfirm)),
      ],
    );
  }
}

class ProfilePageButton extends StatelessWidget {
  const ProfilePageButton({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<UsersBloc, UsersState>(
        builder: (context, state) => state.currentUser?.id == null
            ? const CircleAvatar(radius: 20, child: Icon(Icons.person))
            : GestureDetector(
                onTap: () => context.go('/profile'),
                child: UserAvatar(state.currentUser!.id, radius: 20)));
  }
}

class UsedStorageDisplay extends StatelessWidget {
  const UsedStorageDisplay({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MediaBloc, MediaState>(builder: (context, state) {
      int usedStorageBytes = 0;
      for (var gallery in state.galleries.values) {
        for (var media in gallery.values) {
          if (media.authorId == context.read<UsersBloc>().userId) {
            for (var version in media.versions.values) {
              usedStorageBytes += version.sizeBytes;
            }
          }
        }
      }
      final locale = Localizations.localeOf(context).toString();
      final s = _toHumanReadable(usedStorageBytes, locale);
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(AppLocalizations.of(context)!.cloudStorageUsage,
              style: Theme.of(context).textTheme.titleMedium),
          Text(s,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium!
                  .copyWith(color: Theme.of(context).primaryColor))
        ],
      );
    });
  }

  String _toHumanReadable(int numBytes, String locale) {
    List<String> units = ['B', 'kB', 'MB', 'GB', 'TB', 'PB'];
    if (locale.startsWith('fr')) {
      units = ['o', 'ko', 'Mo', 'Go', 'To', 'Po'];
    }
    const int base = 1024;

    double res = numBytes.toDouble();
    int i = 0;
    while (i < units.length) {
      if (res > base) {
        res = res / base;
        i++;
      } else {
        break;
      }
    }
    final unit = units[i];

    late final NumberFormat format;
    if (res > 1000) {
      format = NumberFormat("#,##0", locale);
    } else if (res > 10) {
      format = NumberFormat("##0", locale);
    } else if (res > 10) {
      format = NumberFormat("#0.0", locale);
    } else {
      format = NumberFormat("0.00", locale);
    }

    return "${format.format(res)} $unit";
  }
}
