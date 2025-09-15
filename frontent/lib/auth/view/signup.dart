import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:app/auth/auth.dart';
import 'package:app/general/wrappers.dart';
import 'package:app/utils.dart';

/// Screen shown to non-yet-registered users who have validated their phone
/// number through SMS OTP.
///
/// Asks for additional information about the user.
class SignupForm extends StatefulWidget {
  const SignupForm({super.key});

  @override
  State<SignupForm> createState() => _SignupFormState();
}

class _SignupFormState extends State<SignupForm> {
  final _firstnameInput = TextEditingController();
  final _lastnameInput = TextEditingController();
  bool _firstInvalid = false;
  bool _lastInvalid = false;

  @override
  void initState() {
    super.initState();
    _firstnameInput.addListener(() {
      setState(() {
        _firstInvalid = _validateName(_firstnameInput.text);
      });
    });
    _lastnameInput.addListener(() {
      setState(() {
        _lastInvalid = _validateName(_lastnameInput.text);
      });
    });
  }

  @override
  void dispose() {
    _firstnameInput.dispose();
    _lastnameInput.dispose();
    super.dispose();
  }

  bool _validateName(String name) {
    final RegExp nameRegExp = RegExp(r"[^a-zA-Z\u00C0-\u017F\s\'\.\-]");
    return nameRegExp.hasMatch(name);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final localization = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    return BlocListener<AuthBloc, AuthState>(
        listenWhen: (previous, current) =>
            previous.step != current.step ||
            previous.errorCounter != current.errorCounter,
        listener: (context, state) {
          switch (state.step) {
            case AuthStep.signupError:
              showErrorSnackBar(localization.signupError, messenger, colors);
              break;
            case AuthStep.authenticatedFirstTime:
              context.read<AuthBloc>().add(GlobalSyncRequested());
              break;
            default:
          }
        },
        child: ColorSwap(
            child: Scaffold(
                appBar: AppBar(
                  backgroundColor: Colors.transparent,
                  leading: BackButton(onPressed: () {
                    context
                        .read<AuthBloc>()
                        .add(const AuthStepSet(AuthStep.otp));
                  }),
                ),
                body: Center(
                  child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 40),
                      child: AutofillGroup(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                          Text(localization.signupScreenTitle,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleLarge),
                          const Padding(padding: EdgeInsets.all(20)),
                          TextField(
                            controller: _firstnameInput,
                            maxLength: 30,
                            textCapitalization: TextCapitalization.words,
                            autofillHints: const <String>[
                              AutofillHints.givenName
                            ],
                            decoration: InputDecoration(
                                labelText: localization.firstname,
                                errorText: _firstInvalid
                                    ? localization.invalidField
                                    : null),
                          ),
                          TextField(
                            controller: _lastnameInput,
                            maxLength: 50,
                            textCapitalization: TextCapitalization.words,
                            autofillHints: const <String>[
                              AutofillHints.familyName
                            ],
                            decoration: InputDecoration(
                                labelText: localization.lastname,
                                errorText: _lastInvalid
                                    ? localization.invalidField
                                    : null),
                          ),
                          const Padding(padding: EdgeInsets.all(10)),
                          RichText(
                              text: TextSpan(
                                  style: Theme.of(context).textTheme.bodyMedium,
                                  children: [
                                TextSpan(text: localization.termsText),
                                TextSpan(
                                    text: localization.termsLinkTitle,
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary),
                                    recognizer: TapGestureRecognizer()
                                      ..onTap = () => launchUrl(Uri.parse(
                                          localization.termsLinkUrl))),
                                const TextSpan(text: '. '),
                                TextSpan(text: localization.privacyText),
                                TextSpan(
                                    text: localization.privacyLinkTitle,
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary),
                                    recognizer: TapGestureRecognizer()
                                      ..onTap = () => launchUrl(Uri.parse(
                                          localization.privacyLinkUrl))),
                                const TextSpan(text: '.'),
                              ]))
                        ]),
                      )),
                ),
                floatingActionButton: Builder(
                  builder: (context) {
                    if (context.select<AuthBloc, bool?>(
                            (bloc) => bloc.state.online) ==
                        null) {
                      return const CircularProgressIndicator();
                    }

                    bool invalid = _lastInvalid ||
                        _firstInvalid ||
                        _firstnameInput.text.isEmpty ||
                        _lastnameInput.text.isEmpty;
                    final locale = Localizations.localeOf(context).toString();
                    return FloatingActionButton.extended(
                      onPressed: invalid
                          ? null
                          : () => context.read<AuthBloc>().add(RegisterPressed(
                              firstname: _firstnameInput.text.trim(),
                              lastname: _lastnameInput.text.trim(),
                              language: locale)),
                      label: Text(localization.createAccount),
                      icon: const Icon(Icons.arrow_forward),
                      foregroundColor: invalid
                          ? Colors.grey[900]
                          : Theme.of(context).colorScheme.onPrimary,
                      backgroundColor: invalid
                          ? Colors.grey[400]
                          : Theme.of(context).colorScheme.primary,
                    );
                  },
                ))));
  }
}
