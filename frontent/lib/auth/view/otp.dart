import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:pinput/pinput.dart';
import 'package:app/auth/auth.dart';

/// Screen where the user gets asked for the One-Time-Passcode
/// that has normally just been sent to his or her number.
class OTPScreen extends StatefulWidget {
  const OTPScreen({super.key});

  @override
  State<OTPScreen> createState() => _OTPScreenState();
}

class _OTPScreenState extends State<OTPScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    return BlocConsumer<AuthBloc, AuthState>(
        listenWhen: (previous, current) =>
            previous.errorCounter != current.errorCounter ||
            previous.step != current.step,
        listener: (context, state) {
          switch (state.step) {
            case AuthStep.otpInvalid:
              _controller.clear();
              break;
            case AuthStep.authenticated:
              context.read<AuthBloc>().add(GlobalSyncRequested());
              break;
            default:
          }
        },
        builder: (context, state) => Scaffold(
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              leading: BackButton(onPressed: () {
                context.read<AuthBloc>().add(const AuthStepSet(AuthStep.phone));
              }),
            ),
            body: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 50),
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      Text(localization.enterOTP),
                      const Padding(padding: EdgeInsets.all(10)),
                      Pinput(
                          controller: _controller,
                          length: 6,
                          autofocus: true,
                          enableSuggestions: false,
                          forceErrorState: state.step == AuthStep.otpInvalid,
                          errorText: localization.invalidOTP,
                          closeKeyboardWhenCompleted: false,
                          androidSmsAutofillMethod:
                              AndroidSmsAutofillMethod.smsRetrieverApi,
                          onCompleted: (String pin) => context
                              .read<AuthBloc>()
                              .add(OTPEntered(otp: pin))),
                      const Padding(padding: EdgeInsets.all(50)),
                      state.online == null
                          ? CircularProgressIndicator(
                              color: Theme.of(context).colorScheme.secondary)
                          : const SizedBox.shrink()
                    ]))));
  }
}
