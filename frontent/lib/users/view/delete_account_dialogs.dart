import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'package:app/users/users.dart';

class DeleteAccountDialog extends StatelessWidget {
  const DeleteAccountDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    return AlertDialog(
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: Text(localization.deleteAccountFirstDialogTitle),
      content: Scrollbar(
          thumbVisibility: true,
          child: SingleChildScrollView(
              child: Text(localization.deleteAccountFirstDialogContent))),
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
            onPressed: () {
              Navigator.pop(context);
              showDialog(
                  context: context,
                  builder: (dialogContext) => const DeleteAccountDataDialog());
            },
            child: Text(
              localization.deleteAccountFirstDialogConfirm,
              textAlign: TextAlign.center,
            )),
      ],
    );
  }
}

class DeleteAccountDataDialog extends StatelessWidget {
  const DeleteAccountDataDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    return AlertDialog(
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: Text(localization.deleteAccountDataDialogTitle),
      content: Scrollbar(
          thumbVisibility: true,
          child: SingleChildScrollView(
              child: Text(localization.deleteAccountDataDialogContent))),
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
            onPressed: () {
              Navigator.pop(context);
              showDialog(
                  context: context,
                  builder: (dialogContext) =>
                      const DeleteAccountLastDialog(deleteData: false));
            },
            child: Text(
              localization.deleteAccountDataDialogConfirmKeepData,
              textAlign: TextAlign.center,
            )),
        TextButton(
            style: ButtonStyle(
                foregroundColor: WidgetStatePropertyAll(
                    Theme.of(context).colorScheme.error)),
            onPressed: () {
              Navigator.pop(context);
              showDialog(
                  context: context,
                  builder: (dialogContext) =>
                      const DeleteAccountLastDialog(deleteData: true));
            },
            child: Text(
              localization.deleteAccountDataDialogConfirmDeleteData,
              textAlign: TextAlign.center,
            )),
      ],
    );
  }
}

class DeleteAccountLastDialog extends StatelessWidget {
  const DeleteAccountLastDialog({super.key, required this.deleteData});
  final bool deleteData;

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    final s1 = deleteData
        ? localization.deleteAccountLastDialogContentDeleteData
        : localization.deleteAccountLastDialogContentKeepData;
    final s2 = localization.deleteAccountLastDialogContentCancelIfLogin;
    return AlertDialog(
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: Text(localization.deleteAccountLastDialogTitle),
      content: Text("$s1\n\n$s2"),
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
            onPressed: () {
              context
                  .read<UsersBloc>()
                  .add(AccountDeleteRequested(deleteAllData: deleteData));
              Navigator.pop(context);
            },
            child: Text(
              localization.deleteMyAccount.toUpperCase(),
              textAlign: TextAlign.center,
            )),
      ],
    );
  }
}
