import 'package:flutter/material.dart';
import 'package:currency_picker/currency_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:intl/intl.dart' show DateFormat;

import 'package:app/events/events.dart';
import 'package:app/expenses/expenses.dart';
import 'package:app/general/wrappers.dart';
import 'package:app/users/users.dart';
import 'package:app/users_events/users_events.dart';
import 'package:app/utils.dart';

class ExpenseCard extends StatelessWidget {
  const ExpenseCard(this.expense, {super.key});
  final Expense expense;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final locale = Localizations.localeOf(context).toString();
    final localization = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final textTheme = Theme.of(context).textTheme;
    const padding = Padding(padding: EdgeInsets.all(10));

    final eventCurrency =
        context.read<EventsBloc>().state.events[expense.eventId]!.currency;
    final isSameCurrency = expense.currency == eventCurrency;
    final eventCurrencyFormat =
        getCurrencyFormatter(context, eventCurrency, symbol: isSameCurrency);
    late String amountString;
    if (isSameCurrency) {
      amountString = eventCurrencyFormat.format(expense.amount);
    } else {
      final expenseFlag = CurrencyUtils.currencyToEmoji(
          CurrencyService().findByCode(expense.currency)!);
      final expenseCurrencyFormat =
          getCurrencyFormatter(context, expense.currency, symbol: false);
      final expenseString =
          "$expenseFlag  ${expenseCurrencyFormat.format(expense.amount)}";
      final eventString = eventCurrencyFormat.format(expense.convertedAmount);
      amountString = "$expenseString = $eventString";
    }

    return BlocListener<ExpensesBloc, ExpensesState>(
        listener: (context, state) {
          switch (state.status) {
            case ExpenseStatus.deleted:
              showSuccessSnackBar(
                  localization.expenseDeleted, messenger, colors);
              Navigator.pop(context);
              break;
            case ExpenseStatus.deleteFailed:
              showErrorSnackBar(
                  localization.expenseDeleteFailed, messenger, colors);
              break;
            default:
          }
        },
        child: ColorSwap(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
          Flexible(
              child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 30, vertical: 40),
                  child: CustomScrollView(slivers: [
                    SliverToBoxAdapter(
                      child: Column(children: [
                        Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              expense.hidden
                                  ? const Icon(Icons.visibility_off)
                                  : const Icon(Icons.visibility),
                              Text(DateFormat.yMd(locale).format(expense.date))
                            ]),
                        padding,
                        Text(expense.title, style: textTheme.titleLarge),
                        padding,
                        Text(amountString, style: textTheme.titleMedium),
                        padding,
                        Text(expense.expenseType == ExpenseType.income
                            ? localization.expenseReceivedBy(
                                getUserName(context, expense.payerId))
                            : localization
                                .paidBy(getUserName(context, expense.payerId))),
                        padding,
                        const Divider(height: 30),
                      ]),
                    ),
                    BeneficiariesView(
                        amount: expense.amount,
                        currency: expense.currency,
                        eventCurrency: eventCurrency,
                        beneficiaries: expense.beneficiaries)
                  ]))),
          Padding(
              padding: const EdgeInsets.only(bottom: 15),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    icon: const Icon(Icons.delete),
                    color: Theme.of(context).colorScheme.error,
                    iconSize: 30,
                    onPressed: () => context
                        .read<ExpensesBloc>()
                        .add(ExpenseDeletePressed(expenseId: expense.id)),
                  ),
                  IconButton(
                      icon: const Icon(Icons.edit),
                      iconSize: 30,
                      onPressed: () {
                        final eventUsersMap = context
                            .read<UsersEventsBloc>()
                            .state
                            .usersEvents[expense.eventId];
                        if (eventUsersMap == null) return;
                        // copy to avoid modifying app state
                        final eventUsersMapCopy = Map.of(eventUsersMap);
                        for (var userId in expense.beneficiaries.keys) {
                          if (!eventUsersMapCopy.containsKey(userId)) {
                            // create fake UserEvent objects for users that have left the event
                            eventUsersMapCopy[userId] = UserEvent(
                                eventId: expense.eventId,
                                userId: userId,
                                participation: ParticipationStatus.no);
                          }
                        }
                        Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                                builder: (context) => ExpenseForm(
                                    eventId: expense.eventId,
                                    eventUsers: eventUsersMapCopy.values,
                                    expense: expense)));
                      })
                ],
              ))
        ])));
  }
}

class ExpensesList extends StatelessWidget {
  const ExpensesList({super.key, required this.eventId});
  final int eventId;

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.read<UsersBloc>().userId;
    return BlocSelector<ExpensesBloc, ExpensesState, List<Expense>>(
      selector: (state) => state.getVisibleExpenses(eventId, currentUserId),
      builder: (context, expenses) => expenses.isEmpty
          ? SliverFillRemaining(
              child: EventCurrencyPlaceholder(eventId),
            )
          : SliverList.separated(
              itemCount: expenses.length,
              separatorBuilder: (context, index) =>
                  const Padding(padding: EdgeInsets.all(5)),
              itemBuilder: (BuildContext context, int index) =>
                  ExpenseTile(expenses[index]),
            ),
    );
  }
}

class EventCurrencyPlaceholder extends StatelessWidget {
  const EventCurrencyPlaceholder(this.eventId, {super.key});
  final int eventId;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(50),
        child: Builder(builder: (context) {
          final event = context
              .select<EventsBloc, Event?>((bloc) => bloc.state.events[eventId]);
          if (event == null) return const SizedBox.shrink();
          final isOrganizer = context.select<UsersEventsBloc, bool>(
              (bloc) => bloc.state.isOrganizer(eventId));
          final currency = CurrencyService().findByCode(event.currency)!;
          final text = Text(
              "${CurrencyUtils.currencyToEmoji(currency)}  ${currency.code}");
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Text(loc.expenseEventCurrencyHeader,
                      style: Theme.of(context).textTheme.bodyLarge)),
              event.centralized && !isOrganizer
                  ? text
                  : OutlinedButton(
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
                                  .read<EventsBloc>()
                                  .add(SetCurrency(eventId, value.code));
                            });
                      },
                      child: text),
              Visibility(
                visible: !event.centralized || isOrganizer,
                child: Padding(
                  padding: const EdgeInsets.all(30),
                  child: Text(
                    loc.expenseEventCurrencyBottom,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            ],
          );
        }),
      ),
    );
  }
}

class ExpenseTile extends StatelessWidget {
  const ExpenseTile(this.expense, {super.key});
  final Expense expense;

  @override
  Widget build(BuildContext context) {
    final bool isIncome = expense.expenseType == ExpenseType.income;
    final loc = AppLocalizations.of(context)!;
    final payer =
        context.read<UsersBloc>().state.getUserWithId(expense.payerId);
    final String payerName = payer?.firstname ?? loc.unknown;
    final subtitleTextStyle = Theme.of(context)
        .textTheme
        .bodyMedium!
        .copyWith(color: getDisabledColor(context));
    final titleTextStyle = Theme.of(context).textTheme.bodyLarge;
    // we make sure the date fits into its SizedBox by laying out the worst case
    const longestMonth = TextSpan(text: 'septembre');
    final w = TextPainter(text: longestMonth, textDirection: TextDirection.ltr);
    w.layout();
    return Padding(
        padding: const EdgeInsets.only(left: 10, right: 20),
        child: InkWell(
            onTap: () => showDialog(
                context: context,
                builder: (dialogContext) => Dialog(
                    child: SizedBox(height: 500, child: ExpenseCard(expense)))),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                  width: w.width * 1.1,
                  child: MonthOverDay(date: expense.date)),
              const Padding(padding: EdgeInsets.only(left: 10)),
              Expanded(
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    expense.hidden
                        ? Row(children: [
                            Text(expense.title, style: titleTextStyle),
                            const Padding(padding: EdgeInsets.all(5)),
                            const Icon(
                              Icons.visibility_off,
                              size: 20,
                            ),
                          ])
                        : Text(expense.title,
                            style: isIncome
                                ? titleTextStyle!.copyWith(
                                    color:
                                        Theme.of(context).colorScheme.tertiary)
                                : titleTextStyle),
                    expense.beneficiaries.length == 1
                        ? Text(
                            "$payerName ➡️ ${getUserName(context, expense.beneficiaries.keys.first, first: true)}",
                            style: subtitleTextStyle,
                          )
                        : Text(
                            expense.expenseType == ExpenseType.income
                                ? loc.expenseReceivedBy(payerName)
                                : loc.paidBy(payerName),
                            style: subtitleTextStyle)
                  ])),
              const Padding(padding: EdgeInsets.only(left: 10)),
              AmountOverBalance(expense),
            ])));
  }
}

class MonthOverDay extends StatelessWidget {
  const MonthOverDay({super.key, required this.date});
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    return Column(
      children: [
        Text(DateFormat(DateFormat.MONTH, locale).format(date)),
        Text(DateFormat(DateFormat.DAY, locale).format(date),
            style: Theme.of(context).textTheme.titleLarge),
      ],
    );
  }
}

class AmountOverBalance extends StatelessWidget {
  const AmountOverBalance(this.expense, {super.key});
  final Expense expense;

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.read<UsersBloc>().userId!;
    final eventCurrency =
        context.read<EventsBloc>().state.events[expense.eventId]!.currency;
    final isSameCurrency = expense.currency == eventCurrency;
    final bool isIncome = expense.expenseType == ExpenseType.income;
    final double balance =
        _getBalance(currentUserId, expense.payerId, isIncome);
    final eventCurrencyFormatter = getCurrencyFormatter(context, eventCurrency);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textTheme = theme.textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
            eventCurrencyFormatter.format(
                isIncome ? -expense.convertedAmount : expense.convertedAmount),
            style: TextStyle(
                fontSize: textTheme.titleMedium!.fontSize,
                color: isIncome ? colors.tertiary : null)),
        if (!isSameCurrency)
          Text(
            getCurrencyFormatter(context, expense.currency, symbol: false)
                .format(expense.amount),
            style: textTheme.bodyMedium!
                .copyWith(color: getDisabledColor(context)),
          ),
        Text(eventCurrencyFormatter.format(balance),
            style: TextStyle(
                color: balance == 0
                    ? theme.disabledColor
                    : (balance > 0 ? colors.tertiary : colors.error),
                fontSize: textTheme.titleSmall!.fontSize)),
      ],
    );
  }

  double _getBalance(int currentUserId, int payerId, bool isIncome) {
    final double paid = currentUserId == payerId ? expense.amount : 0;
    final ExpenseShare? share = expense.beneficiaries[currentUserId];
    late double balance;
    if (share == null) {
      balance = paid;
    } else if (share.amount != null) {
      balance = paid - share.amount!;
    } else {
      final weight = share.weight ?? 0;
      final spent = expense.amountRemaining * weight / expense.norm;
      balance = isIncome ? spent - paid : paid - spent;
    }
    if (expense.exchangeRate != null) {
      return balance / expense.exchangeRate!;
    }
    return balance;
  }
}
