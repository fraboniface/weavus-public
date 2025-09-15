import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'package:app/general/wrappers.dart';
import 'package:app/users/users.dart';
import 'package:app/utils.dart';

class PersonalInfo extends StatefulWidget {
  const PersonalInfo({super.key});

  @override
  State<PersonalInfo> createState() => _PersonalInfoState();
}

class _PersonalInfoState extends State<PersonalInfo> {
  User? _user;
  final _firstnameController = TextEditingController();
  final _lastnameController = TextEditingController();
  var _modified = false;

  @override
  void initState() {
    super.initState();
    _user = context.read<UsersBloc>().state.currentUser;
    if (_user != null) {
      _firstnameController.text = _user?.firstname ?? '';
      _lastnameController.text = _user?.lastname ?? '';
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _user = context.watch<UsersBloc>().state.currentUser;
    _modified = false; // this is a test and might not work
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final localization = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    return BlocListener<UsersBloc, UsersState>(
        listener: (context, state) {
          switch (state.status) {
            case UserStatus.editSuccessful:
              showSuccessSnackBar(localization.infoUpdated, messenger, colors);
              break;
            case UserStatus.editFailed || UserStatus.pictureChangeFailed:
              showErrorSnackBar(localization.userEditFailed, messenger, colors);
              break;
            default:
          }
        },
        child: ColorSwap(
            child: Scaffold(
                appBar: AppBar(title: Text(localization.personalInfo)),
                body: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Column(children: [
                      Row(children: [
                        Expanded(
                            child: Text(localization.firstname,
                                style: Theme.of(context).textTheme.bodyLarge)),
                        Expanded(
                            child: TextFormField(
                                controller: _firstnameController,
                                validator: (s) =>
                                    _validateName(s, localization),
                                autovalidateMode:
                                    AutovalidateMode.onUserInteraction,
                                maxLength: 30,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                onChanged: (value) => _checkIfModified()))
                      ]),
                      Row(children: [
                        Expanded(
                            child: Text(localization.lastname,
                                style: Theme.of(context).textTheme.bodyLarge)),
                        Expanded(
                            child: TextFormField(
                                controller: _lastnameController,
                                validator: (s) =>
                                    _validateName(s, localization),
                                autovalidateMode:
                                    AutovalidateMode.onUserInteraction,
                                maxLength: 50,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                onChanged: (value) => _checkIfModified()))
                      ]),
                      Row(children: [
                        Expanded(
                            child: Text(localization.phone,
                                style: Theme.of(context).textTheme.bodyLarge)),
                        Expanded(
                            child: TextFormField(
                                initialValue: _user?.username,
                                onChanged: (value) => _checkIfModified(),
                                enabled: false))
                      ]),
                      Padding(
                          padding: const EdgeInsets.only(top: 20.0),
                          child: ElevatedButton(
                              onPressed: !_modified
                                  ? null
                                  : () => context.read<UsersBloc>().add(
                                      EditUser(
                                          firstname: _firstnameController.text,
                                          lastname: _lastnameController.text,
                                          username: _user!.username)),
                              style: ButtonStyle(
                                  minimumSize: WidgetStateProperty.all(
                                      const Size(double.infinity, 60))),
                              child: Text(localization.saveUpdates,
                                  style: TextStyle(
                                      fontSize: Theme.of(context)
                                          .textTheme
                                          .labelLarge!
                                          .fontSize))))
                    ])))));
  }

  void _checkIfModified() {
    setState(() {
      if (_validateName(_firstnameController.text) != null ||
          _validateName(_lastnameController.text) != null) {
        _modified = false;
      } else {
        _modified = (_firstnameController.text != _user?.firstname) ||
            (_lastnameController.text != _user?.lastname);
      }
    });
  }

  String? _validateName(String? name, [AppLocalizations? loc]) {
    final RegExp nameRegExp = RegExp(r"[^a-zA-Z\u00C0-\u017F\s\'\.\-]");
    if (name != null && nameRegExp.hasMatch(name)) {
      return loc?.invalidField ?? 'arbitrary string';
    }
    return null;
  }
}
