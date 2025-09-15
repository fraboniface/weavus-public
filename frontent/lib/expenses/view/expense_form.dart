import 'package:flutter/material.dart';

import 'package:currency_picker/currency_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:intl/intl.dart';

import 'package:app/events/events.dart';
import 'package:app/expenses/expenses.dart';
import 'package:app/extensions.dart';
import 'package:app/general/wrappers.dart';
import 'package:app/users/users.dart';
import 'package:app/users_events/users_events.dart';
import 'package:app/utils.dart';

const buttonsWidthRatio = 0.6;

class ExpenseForm extends StatelessWidget {
  const ExpenseForm(
      {super.key,
      required this.eventId,
      required this.eventUsers,
      this.expense});
  final Iterable<UserEvent> eventUsers;
  final int eventId;
  final Expense? expense;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final localization = AppLocalizations.of(context)!;
    final event = context.read<EventsBloc>().state.events[eventId]!;
    return BlocProvider(
        create: (context) => ExpenseFormBloc(
            expensesRepository: context.read<ExpensesRepository>(),
            eventId: eventId,
            isGroup: event.isGroup,
            centralized: event.centralized,
            eventCurrency: event.currency,
            expense: expense,
            currentUser: context.read<UsersBloc>().state.currentUser,
            eventUsers: eventUsers),
        child: BlocListener<ExpenseFormBloc, ExpenseFormState>(
            listenWhen: (previous, current) =>
                previous.status != current.status,
            listener: (context, state) {
              final messenger = ScaffoldMessenger.of(context);
              switch (state.status) {
                case ExpenseStatus.created || ExpenseStatus.updated:
                  Navigator.of(context).pop();
                  break;
                case ExpenseStatus.creationFailed:
                  showErrorSnackBar(
                      localization.expenseCreationFailed, messenger, colors);
                  break;
                case ExpenseStatus.updateFailed:
                  showErrorSnackBar(
                      localization.expenseUpdateFailed, messenger, colors);
                  break;
                default:
              }
            },
            child: ColorSwap(
                child: Scaffold(
                    appBar: AppBar(
                      title: Text(expense == null
                          ? localization.newExpense
                          : localization.editExpense),
                      actions: [
                        BlocBuilder<ExpenseFormBloc, ExpenseFormState>(
                            builder: (context, state) {
                          final invalid = state.title.isEmpty ||
                              state.amount == null ||
                              state.amount! <= 0 ||
                              (state.norm == 0 && state.amountRemaining != 0) ||
                              (state.currency != event.currency &&
                                  state.exchangeRate == null);
                          final int? currentUserId =
                              context.read<UsersBloc>().userId;
                          final bool hiddenToCurrentUser = state.hidden &&
                              state.payerId != currentUserId &&
                              (state.beneficiaries[currentUserId] ?? 0) == 0;
                          final bloc = context.read<ExpenseFormBloc>();
                          return Padding(
                              padding: const EdgeInsets.only(right: 20),
                              child: state.status == ExpenseStatus.loading
                                  ? const CircularProgressIndicator()
                                  : IconButton(
                                      style: ButtonStyle(
                                          backgroundColor:
                                              WidgetStatePropertyAll(invalid
                                                  ? Colors.grey
                                                  : Theme.of(context)
                                                      .colorScheme
                                                      .primary)),
                                      icon: const Icon(Icons.check),
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onPrimary,
                                      onPressed: invalid
                                          ? null
                                          : () async {
                                              bool? confirmed = true;
                                              if (hiddenToCurrentUser) {
                                                confirmed = await showDialog(
                                                    context: context,
                                                    builder: (context) =>
                                                        AlertDialog(
                                                          title: Text(localization
                                                              .hiddenExpenseDialogTitle),
                                                          actions: [
                                                            TextButton(
                                                                onPressed: () =>
                                                                    Navigator.pop(
                                                                        context,
                                                                        false),
                                                                child: Text(
                                                                    localization
                                                                        .hiddenExpenseDialogCancel)),
                                                            TextButton(
                                                                onPressed: () =>
                                                                    Navigator.pop(
                                                                        context,
                                                                        true),
                                                                child: Text(
                                                                    localization
                                                                        .hiddenExpenseDialogConfirm))
                                                          ],
                                                        ));
                                              }
                                              if (confirmed == true) {
                                                if (expense != null) {
                                                  bloc.add(
                                                      ExpenseUpdatePressed());
                                                } else {
                                                  bloc.add(
                                                      ExpenseCreatePressed());
                                                }
                                              }
                                            }));
                        })
                      ],
                    ),
                    body: Padding(
                      padding: const EdgeInsets.symmetric(
                          vertical: 20, horizontal: 30),
                      child: CustomScrollView(slivers: [
                        SliverToBoxAdapter(
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                            ExpenseTitleInput(autofocus: expense == null),
                            const Padding(padding: EdgeInsets.all(10)),
                            ExpenseAmountInput(
                                eventId: eventId,
                                eventCurrency: event.currency),
                            const Padding(padding: EdgeInsets.all(10)),
                            const ExpenseDateInput(),
                            const Padding(padding: EdgeInsets.all(10)),
                            ExpensePayerInput(usersIds: <int>[
                              for (var ue in eventUsers) ue.userId
                            ]),
                            BlocSelector<ExpenseFormBloc, ExpenseFormState,
                                    bool>(
                                selector: (state) => state.hidden,
                                builder: (context, hidden) => CheckboxListTile(
                                    contentPadding:
                                        const EdgeInsets.symmetric(vertical: 5),
                                    title: Text(localization.hideExpenseOption),
                                    value: hidden,
                                    onChanged: (_) => context
                                        .read<ExpenseFormBloc>()
                                        .add(ExpenseToggleHidden()))),
                            const Divider(),
                            Stack(alignment: Alignment.centerLeft, children: [
                              BlocSelector<ExpenseFormBloc, ExpenseFormState,
                                      bool?>(
                                  selector: (state) =>
                                      state.allParticipantsBenefit,
                                  builder: (context, value) => Checkbox(
                                      value: value,
                                      onChanged: (_) => context
                                          .read<ExpenseFormBloc>()
                                          .add(ExpenseToggleBeneficiaries()))),
                              Center(
                                  child: Text(localization.beneficiaries,
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge))
                            ]),
                            const Divider(),
                            const Padding(padding: EdgeInsets.all(5)),
                          ]),
                        ),
                        BeneficiariesEdit(
                          eventUsers: eventUsers.toList(),
                          isGroup: event.isGroup,
                          centralized: event.centralized,
                        )
                      ]),
                    )))));
  }
}

class ExpenseTitleInput extends StatelessWidget {
  const ExpenseTitleInput({super.key, this.autofocus = false});
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    return BlocBuilder<ExpenseFormBloc, ExpenseFormState>(
      buildWhen: (previous, current) =>
          previous.title != current.title ||
          previous.expenseType != current.expenseType,
      builder: (context, state) {
        return Row(children: [
          Expanded(
              child: TextFormField(
            autofocus: autofocus,
            maxLines: null,
            textCapitalization: TextCapitalization.sentences,
            initialValue: state.title,
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
            onChanged: (title) =>
                context.read<ExpenseFormBloc>().add(ExpenseTitleChanged(title)),
            decoration: InputDecoration(labelText: localization.title),
          )),
          MenuAnchor(
              builder: (context, controller, child) => TextButton(
                    onPressed: () {
                      if (controller.isOpen) {
                        controller.close();
                      } else {
                        controller.open();
                      }
                    },
                    child: Row(children: [
                      Text(_getTypeString(localization, state.expenseType),
                          style: Theme.of(context).textTheme.bodyMedium),
                      const Icon(Icons.arrow_drop_down)
                    ]),
                  ),
              menuChildren: List<MenuItemButton>.of(ExpenseType.values.map(
                  (expenseType) => MenuItemButton(
                      onPressed: () => context
                          .read<ExpenseFormBloc>()
                          .add(ExpenseTypeChanged(expenseType)),
                      child:
                          Text(_getTypeString(localization, expenseType)))))),
        ]);
      },
    );
  }

  String _getTypeString(
      AppLocalizations localization, ExpenseType expenseType) {
    switch (expenseType) {
      case ExpenseType.expense:
        return localization.expenseTypeExpense;
      case ExpenseType.income:
        return localization.expenseTypeIncome;
      case ExpenseType.transfer:
        return localization.expenseTypeTransfer;
    }
  }
}

class ExpenseAmountInput extends StatelessWidget {
  const ExpenseAmountInput(
      {super.key, required this.eventId, required this.eventCurrency});
  final int eventId;
  final String eventCurrency;

  @override
  Widget build(BuildContext context) {
    final formatter = getCurrencyFormatter(context, eventCurrency);
    final loc = AppLocalizations.of(context)!;
    final eventExpenses =
        context.read<ExpensesBloc>().state.expenses[eventId]?.values ?? [];
    final usedCurrencies = <String>{for (var e in eventExpenses) e.currency};
    final favorites = (usedCurrencies..add(eventCurrency));
    final userCurrency =
        context.read<UsersBloc>().state.currentUser?.preferredCurrency;
    if (userCurrency != null) {
      favorites.add(userCurrency);
    }
    return BlocBuilder<ExpenseFormBloc, ExpenseFormState>(
        buildWhen: (previous, current) =>
            (previous.amount != current.amount) ||
            (previous.currency != current.currency) ||
            (previous.exchangeRate != current.exchangeRate),
        builder: (context, state) {
          final currency = CurrencyService().findByCode(state.currency)!;
          final currencyFlag = CurrencyUtils.currencyToEmoji(currency);
          final baseWidget = Row(children: [
            Expanded(
                child: TextFormField(
              initialValue: state.amount?.toString(),
              onTapOutside: (_) => FocusScope.of(context).unfocus(),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              onChanged: (amount) => context.read<ExpenseFormBloc>().add(
                  ExpenseAmountChanged(
                      double.tryParse(amount.replaceAll(',', '.')))),
              decoration: InputDecoration(
                  labelText: AppLocalizations.of(context)!.expenseAmount),
            )),
            OutlinedButton(
                onPressed: () {
                  showCurrencyPicker(
                    context: context,
                    favorite: favorites.toList(),
                    theme: CurrencyPickerThemeData(
                        inputDecoration: InputDecoration(
                            icon: const Icon(Icons.search),
                            hintText: loc.expenseCurrencySearchHint),
                        bottomSheetHeight:
                            MediaQuery.of(context).size.height * 0.8),
                    onSelect: (Currency value) {
                      double? lastRate;
                      if (value.code != eventCurrency) {
                        final expensesWithCurrency = eventExpenses
                            .where((e) => e.currency == value.code)
                            .toList();
                        if (expensesWithCurrency.isNotEmpty) {
                          expensesWithCurrency
                              .sort((a, b) => b.date.compareTo(a.date));
                          lastRate = expensesWithCurrency.first.exchangeRate;
                        }
                      }
                      context
                          .read<ExpenseFormBloc>()
                          .add(ExpenseCurrencyChanged(value.code, lastRate));
                    },
                  );
                },
                child: Text("$currencyFlag  ${currency.code}"))
          ]);
          if (currency.code == eventCurrency) {
            return baseWidget;
          }
          String convertedAmountString = '';
          if (state.exchangeRate != null && state.amount != null) {
            final double convertedAmount = state.amount! / state.exchangeRate!;
            convertedAmountString = formatter.format(convertedAmount);
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              baseWidget,
              const Padding(padding: EdgeInsets.only(bottom: 5)),
              Row(
                children: [
                  Expanded(
                      child: TextFormField(
                    key: ValueKey(state.currency),
                    initialValue: state.exchangeRate?.roundToDouble() ==
                            state.exchangeRate
                        ? state.exchangeRate?.toInt().toString()
                        : state.exchangeRate?.toString(),
                    onTapOutside: (_) => FocusScope.of(context).unfocus(),
                    onChanged: (value) {
                      final newRate = double.tryParse(value);
                      if (newRate != null) {
                        context
                            .read<ExpenseFormBloc>()
                            .add(ExpenseExchangeRateChanged(newRate));
                      }
                    },
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                        label: Text(loc.expenseRateLabel(
                            eventCurrency, state.currency)),
                        labelStyle: Theme.of(context).textTheme.bodyMedium),
                  )),
                  const Spacer(),
                  Expanded(
                      child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        loc.expenseAfterConversionLabel,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const Padding(padding: EdgeInsets.only(bottom: 5)),
                      Text(convertedAmountString,
                          style: Theme.of(context).textTheme.bodyLarge)
                    ],
                  )),
                ],
              )
            ],
          );
        });
  }
}

class ExpenseDateInput extends StatelessWidget {
  const ExpenseDateInput({super.key});

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final formatter = DateFormat.yMMMEd(locale);
    return BlocBuilder<ExpenseFormBloc, ExpenseFormState>(
      buildWhen: (previous, current) => !previous.date.isSameDate(current.date),
      builder: (context, state) {
        return Row(children: [
          Expanded(
              child: Text(AppLocalizations.of(context)!.expenseDate,
                  style: Theme.of(context).textTheme.bodyLarge)),
          SizedBox(
              width: MediaQuery.of(context).size.width * buttonsWidthRatio,
              child: OutlinedButton(
                  onPressed: () => _selectDate(context, state.date),
                  child: Text(formatter.format(state.date),
                      style: TextStyle(
                          fontSize: Theme.of(context)
                              .textTheme
                              .bodyLarge!
                              .fontSize))))
        ]);
      },
    );
  }

  void _selectDate(BuildContext context, DateTime previousDate) async {
    const int allowedYearsInPast = 10;
    const int allowedYearsInFuture = 3;
    const int daysInYear = 365;
    final bloc = context.read<ExpenseFormBloc>();
    final DateTime? newDate = await showDatePicker(
        context: context,
        initialDate: previousDate,
        firstDate: DateTime.now()
            .subtract(const Duration(days: allowedYearsInPast * daysInYear)),
        lastDate: DateTime.now()
            .add(const Duration(days: allowedYearsInFuture * daysInYear)));
    if (newDate == null) return;
    if (!previousDate.isSameDate(newDate)) {
      bloc.add(ExpenseDateChanged(newDate));
    }
  }
}

class ExpensePayerInput extends StatelessWidget {
  const ExpensePayerInput({super.key, required this.usersIds});
  final List<int> usersIds;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return BlocBuilder<ExpenseFormBloc, ExpenseFormState>(
      buildWhen: (previous, current) =>
          previous.payerId != current.payerId ||
          previous.expenseType != current.expenseType,
      builder: (context, state) {
        return Row(children: [
          Expanded(
              child: Text(
                  state.expenseType == ExpenseType.income
                      ? loc.expenseReceivedBy('')
                      : loc.paidBy(''),
                  style: Theme.of(context).textTheme.bodyLarge)),
          SizedBox(
              width: MediaQuery.of(context).size.width * buttonsWidthRatio,
              child: MenuAnchor(
                builder: (context, controller, child) => OutlinedButton(
                    onPressed: () {
                      if (controller.isOpen) {
                        controller.close();
                      } else {
                        controller.open();
                      }
                    },
                    child: Text(getUserName(context, state.payerId),
                        style: TextStyle(
                            fontSize: Theme.of(context)
                                .textTheme
                                .bodyLarge!
                                .fontSize))),
                menuChildren: List<MenuItemButton>.of((usersIds
                      ..sort((a, b) => getUserName(context, a)
                          .diacriticCompareTo(getUserName(context, b))))
                    .map((userId) => MenuItemButton(
                          onPressed: () => context
                              .read<ExpenseFormBloc>()
                              .add(ExpensePayerChanged(userId)),
                          child: Text(getUserName(context, userId)),
                        ))),
              ))
        ]);
      },
    );
  }
}
