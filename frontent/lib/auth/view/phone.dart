import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:intl_phone_number_input/intl_phone_number_input.dart';

import 'package:app/auth/auth.dart';

/// Start screen accessed when the user opens the app for the first time
/// or is logged out.
///
/// Shows an app logo, a small text, and asks the user for his phone number.
class PhoneScreen extends StatefulWidget {
  const PhoneScreen({super.key, this.initNumber});
  final PhoneNumber? initNumber;

  @override
  State<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends State<PhoneScreen> {
  late PhoneNumber _number;
  bool _invalid = false;

  @override
  void initState() {
    super.initState();
    _number = widget.initNumber ??
        PhoneNumber(isoCode: Platform.localeName.split('_').last);
  }

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final size = MediaQuery.of(context).size;
    return BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state.step == AuthStep.phoneInvalid && mounted) {
            setState(() {
              _invalid = true;
            });
          }
        },
        child: SafeArea(
            child: DecoratedBox(
                decoration: BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: colors.brightness == Brightness.dark
                            ? [colors.primary, Colors.transparent]
                            : [colors.primary, colors.primaryContainer])),
                child: Scaffold(
                    backgroundColor: Colors.transparent,
                    body: Center(
                        child: Padding(
                            padding: const EdgeInsetsDirectional.all(20),
                            child: Column(
                              mainAxisSize: MainAxisSize.max,
                              children: [
                                const Spacer(flex: 2),
                                SizedBox.square(
                                    dimension: size.height * 0.3,
                                    child: Image.asset(
                                        colors.brightness == Brightness.dark
                                            ? 'assets/logo_blanc.png'
                                            : 'assets/logo_noir.png')),
                                const Spacer(),
                                Text(localization.enterPhone,
                                    textAlign: TextAlign.center),
                                const Padding(padding: EdgeInsets.all(10)),
                                SizedBox(
                                    width: size.width * 0.8,
                                    child: InternationalPhoneNumberInput(
                                      spaceBetweenSelectorAndTextField: 20,
                                      onInputChanged: (PhoneNumber value) {
                                        if (mounted) {
                                          setState(() {
                                            _number = value;
                                          });
                                        }
                                      },
                                      autoValidateMode:
                                          AutovalidateMode.disabled,
                                      autofillHints: const <String>[
                                        AutofillHints.telephoneNumberNational
                                      ],
                                      initialValue: _number,
                                      formatInput: true,
                                      inputDecoration: InputDecoration(
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 15),
                                          border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(15)),
                                          hintText: localization.phone,
                                          errorText: _invalid
                                              ? localization.badNumber
                                              : null),
                                      selectorConfig: SelectorConfig(
                                          countryComparator: (a, b) => a
                                              .dialCode!
                                              .compareTo(b.dialCode!),
                                          trailingSpace: false,
                                          setSelectorButtonAsPrefixIcon: false),
                                    )),
                                const Spacer(flex: 4),
                              ],
                            ))),
                    floatingActionButton: Builder(builder: (context) {
                      if (context.select<AuthBloc, bool?>(
                              (bloc) => bloc.state.online) ==
                          null) {
                        return CircularProgressIndicator(
                            color: colors.secondary);
                      }

                      bool canSubmit = false;
                      if (_number.phoneNumber != null &&
                          _number.dialCode != null) {
                        if (_number.phoneNumber!.isNotEmpty &&
                            !_number.dialCode!.contains(_number.phoneNumber!)) {
                          canSubmit = true;
                        }
                      }
                      return FloatingActionButton(
                          onPressed: canSubmit
                              ? () => context
                                  .read<AuthBloc>()
                                  .add(PhoneNumberEntered(_number))
                              : null,
                          foregroundColor:
                              canSubmit ? colors.onSecondary : Colors.grey[900],
                          backgroundColor:
                              canSubmit ? colors.secondary : Colors.grey[400],
                          child: const Icon(Icons.arrow_forward));
                    })))));
  }
}
