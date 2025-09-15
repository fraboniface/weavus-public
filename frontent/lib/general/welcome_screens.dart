import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:introduction_screen/introduction_screen.dart';

import 'package:app/notifications/notifications.dart';
import 'package:app/users/users.dart';

class WelcomeScreens extends StatelessWidget {
  const WelcomeScreens({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    const double iconSize = 40;
    const double otherSize = 50;
    const decoration = PageDecoration(
      pageMargin: EdgeInsets.only(bottom: 20),
      titlePadding: EdgeInsets.fromLTRB(30, 10, 30, 0),
      bodyPadding: EdgeInsets.fromLTRB(30, 20, 30, 0),
      imagePadding: EdgeInsets.fromLTRB(30, 50, 30, 30),
      imageFlex: 2,
    );
    return SafeArea(
        child: BlocBuilder<UsersBloc, UsersState>(builder: (context, state) {
      final currentUser = state.currentUser;
      if (currentUser == null) {
        return const CircularProgressIndicator();
      }
      return IntroductionScreen(
        dotsDecorator:
            DotsDecorator(activeColor: Theme.of(context).colorScheme.primary),
        next: const Icon(Icons.arrow_forward, size: iconSize),
        done: const Icon(Icons.check, size: iconSize),
        onDone: () async {
          final nav = Navigator.of(context);
          final notifsAllowed =
              await NotificationsService.isNotificationAllowed();
          if (!notifsAllowed) {
            await NotificationsService.requestPermission();
          }
          nav.popUntil(ModalRoute.withName('/'));
        },
        pages: [
          PageViewModel(
            title: loc.welcomeScreen1Title(currentUser.firstname),
            bodyWidget: FilledButton(
                child: Text(currentUser.profilePicture != null
                    ? loc.welcomeScreen1ChangePicture
                    : loc.welcomeScreen1AddPicture),
                onPressed: () => showDialog(
                    context: context,
                    builder: (BuildContext context) =>
                        const ProfilePictureDialog())),
            image: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 50),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    const UserAvatar(0, radius: otherSize),
                    const Text('🤝', style: TextStyle(fontSize: otherSize)),
                    state.status == UserStatus.loading
                        ? const SizedBox(
                            height: 2 * otherSize,
                            width: 2 * otherSize,
                            child: CircularProgressIndicator())
                        : UserAvatar(currentUser.id, radius: otherSize)
                  ],
                )),
            decoration: const PageDecoration(
                titlePadding:
                    EdgeInsets.symmetric(horizontal: 30, vertical: 20),
                bodyPadding: EdgeInsets.symmetric(horizontal: 30, vertical: 20),
                footerFlex: 0),
          ),
          PageViewModel(
              title: loc.welcomeScreen2Title,
              body: loc.welcomeScreen2Body,
              image: Image.asset('assets/intro_general.png'),
              decoration: decoration),
          PageViewModel(
              title: loc.welcomeScreen3Title,
              body: loc.welcomeScreen3Body,
              image: Image.asset('assets/intro_event.png'),
              decoration: decoration),
          PageViewModel(
              title: loc.welcomeScreen4Title,
              body: loc.welcomeScreen4Body,
              image: const Text(
                '👍',
                style: TextStyle(fontSize: otherSize),
              ),
              decoration: decoration),
          PageViewModel(
              title: loc.welcomeScreen5Title,
              body: loc.welcomeScreen5Body,
              image: const Text(
                '🔔',
                style: TextStyle(fontSize: otherSize),
              ),
              footer: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 30),
                  child: WelcomeNotificationsWidget()),
              decoration: decoration.copyWith(footerFlex: 0, imageFlex: 1)),
        ],
      );
    }));
  }
}

class WelcomeNotificationsWidget extends StatefulWidget {
  const WelcomeNotificationsWidget({super.key});

  @override
  State<WelcomeNotificationsWidget> createState() =>
      _WelcomeNotificationsWidgetState();
}

class _WelcomeNotificationsWidgetState
    extends State<WelcomeNotificationsWidget> {
  late Future<bool> _allowedFuture;

  @override
  void initState() {
    super.initState();
    _allowedFuture = NotificationsService.isNotificationAllowed();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final button = FilledButton(
      child: Text(loc.welcomeScreen5AllowNotifications),
      onPressed: () async {
        await NotificationsService.requestPermission();
        setState(() {
          _allowedFuture = NotificationsService.isNotificationAllowed();
        });
      },
    );
    return FutureBuilder(
        future: _allowedFuture,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return button;
          final bool allowed = snapshot.data!;
          if (!allowed) return button;
          return Text(
            loc.welcomeScreen5NotificationsAllowed,
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodyLarge!
                .copyWith(color: Theme.of(context).colorScheme.tertiary),
          );
        });
  }
}
