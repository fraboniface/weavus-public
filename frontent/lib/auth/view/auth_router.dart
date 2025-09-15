import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'package:app/auth/auth.dart';
import 'package:app/general/general.dart';
import 'package:app/special_chat/special_chat.dart';
import 'package:app/users/users.dart';
import 'package:app/utils.dart';

/// Root widget that determines if the user can access the app depending
/// on [AuthState.authenticated].
///
/// On startup [authenticated] is [null] and this shows a splash screen.
///
/// The app attemps to log the user in automatically by making a request to
/// the backend using the stored access and refresh tokens.
///
/// If no access token is found or if the backend returns a 401 error,
/// [authenticated] becomes false and the user sees the login screen.
///
/// If the request is a success, [authenticated] becomes true and the
/// user access his or her home page.
///
/// While waiting for the response, the app checks if a non-null [currentUser]
/// has been restored from [UsersBloc]. If yes, [authenticated] becomes
/// true and the user can access the app, albeit in offline mode.
/// If that happens, a failed request due to lack of connectivity will not log the user out.
/// If the request completes, then the resulting [AuthState] and screen are the same as described above.
class AuthRouter extends StatelessWidget {
  const AuthRouter({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<UsersBloc, UsersState>(
      listenWhen: (previous, current) =>
          previous.currentUser == null && current.currentUser != null,
      listener: (context, state) {
        if (state.currentUser != null) {
          // Set first intro message in special chat
          context.read<SpecialChatBloc>().add(SpecialChatSetIntroMessages([
                SpecialMessage(
                    text: AppLocalizations.of(context)!.introMessage1,
                    sentAt: state.currentUser!.createdAt,
                    category: SpecialMessageType.intro),
              ]));
        }
      },
      child: BlocConsumer<AuthBloc, AuthState>(
        listenWhen: (previous, current) => previous.online != current.online,
        listener: (context, state) {
          if (state.online == false) {
            showInfoSnackBar(AppLocalizations.of(context)!.noInternetConnection,
                ScaffoldMessenger.of(context),
                duration: const Duration(seconds: 4));
          }
        },
        builder: (context, state) {
          switch (state.authenticated) {
            case null:
              _autoLogIn(context);
              return Icon(
                Icons.bolt,
                size: 100.0,
                color: Colors.yellow[600],
              );
            case true:
              return const HomePage();
            case false:
              {
                switch (state.step) {
                  case AuthStep.initial ||
                        AuthStep.phone ||
                        AuthStep.phoneInvalid:
                    return PhoneScreen(initNumber: state.phoneNumber);

                  case AuthStep.otp || AuthStep.otpInvalid:
                    return const OTPScreen();

                  case AuthStep.signup || AuthStep.signupError:
                    return const SignupForm();

                  case AuthStep.authenticated ||
                        AuthStep.authenticatedFirstTime:
                    return const HomePage();
                }
              }
          }
        },
      ),
    );
  }

  void _autoLogIn(BuildContext context) async {
    log("In autologin");
    context.read<AuthBloc>().add(GlobalSyncRequested());
    if (context.read<UsersBloc>().state.currentUser != null) {
      log("Locally authenticated");
      context.read<AuthBloc>().add(AuthenticatedFromLocalData());
    }
  }
}
