import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:intl/intl.dart';

import 'package:app/events/events.dart';
import 'package:app/expenses/expenses.dart';
import 'package:app/general/wrappers.dart';
import 'package:app/users/users.dart';
import 'package:app/users_events/users_events.dart';
import 'package:app/utils.dart';

import 'balances_widgets.dart';
import 'expenses_widgets.dart';

class EventExpenses extends StatefulWidget {
  const EventExpenses({super.key, required this.eventId});
  final int eventId;

  @override
  State<EventExpenses> createState() => _EventExpensesState();
}

class _EventExpensesState extends State<EventExpenses>
    with SingleTickerProviderStateMixin {
  late TabController _controller;
  bool _hideFab = false;

  @override
  void initState() {
    super.initState();
    _controller = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final int eventId = widget.eventId;
    final colors = Theme.of(context).colorScheme;
    final localization = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    return BlocListener<ExpensesBloc, ExpensesState>(
        listener: (context, state) {
          switch (state.status) {
            case ExpenseStatus.created:
              showSuccessSnackBar(
                  localization.transferCreated, messenger, colors);
              break;
            case ExpenseStatus.creationFailed:
              showErrorSnackBar(
                  localization.transferCreationFailed, messenger, colors);
              break;
            default:
          }
        },
        child: ColorSwap(
            child: Scaffold(
          extendBody: true,
          body: NestedScrollView(
              headerSliverBuilder: (context, innerBoxIsScrolled) => [
                    SliverAppBar(
                        pinned: true,
                        automaticallyImplyLeading: false,
                        title: TabBar(
                            controller: _controller,
                            onTap: (index) {
                              setState(() {
                                _hideFab = index != 0;
                              });
                            },
                            tabs: [
                              Tab(
                                text: localization.expensesTab,
                              ),
                              Tab(text: localization.balances)
                            ]))
                  ],
              body: TabBarView(
                  controller: _controller,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    CustomScrollView(
                        physics: const BouncingScrollPhysics(),
                        slivers: [
                          SliverToBoxAdapter(
                              child: MainExpenseIndicators(eventId: eventId)),
                          ExpensesList(eventId: eventId),
                          const SliverPadding(
                              padding: EdgeInsets.only(
                                  bottom: kBottomNavigationBarHeight))
                        ]),
                    CustomScrollView(slivers: [
                      BalancesList(eventId: eventId),
                      SliverToBoxAdapter(
                        child: Padding(
                            padding: const EdgeInsets.fromLTRB(15, 30, 0, 10),
                            child: Text(localization.transfers,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.titleLarge)),
                      ),
                      TransfersList(eventId: eventId),
                      const SliverPadding(
                          padding: EdgeInsets.only(
                              bottom: kBottomNavigationBarHeight))
                    ])
                  ])),
          floatingActionButton: _hideFab
              ? null
              : FloatingActionButton(
                  onPressed: () {
                    final eventUsersMap = context
                        .read<UsersEventsBloc>()
                        .state
                        .usersEvents[eventId];
                    if (eventUsersMap == null) return;
                    Navigator.of(context).push(MaterialPageRoute(
                        builder: (context) => ExpenseForm(
                            eventUsers: eventUsersMap.values,
                            eventId: eventId)));
                  },
                  child: const Icon(Icons.add)),
        )));
  }
}

class MainExpenseIndicators extends StatelessWidget {
  const MainExpenseIndicators({super.key, required this.eventId});
  final int eventId;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    return Builder(builder: (context) {
      final eventCurrency = context.select<EventsBloc, String>(
          (bloc) => bloc.state.events[eventId]!.currency);
      final formatter =
          NumberFormat.simpleCurrency(name: eventCurrency, locale: locale);
      final expenses = context.select<ExpensesBloc, Iterable<Expense>>(
          (bloc) => bloc.state.expenses[eventId]?.values ?? []);
      final int? currentUserId = context.read<UsersBloc>().userId;
      final userRecord = getRecordsFromExpenses(expenses)[currentUserId];
      final double balance = userRecord == null
          ? 0
          : userRecord.paid - userRecord.spent - userRecord.received;
      final double spent = userRecord == null ? 0 : userRecord.spent;
      return Padding(
          padding: const EdgeInsets.fromLTRB(20, 30, 20, 10),
          child: Column(children: [
            Row(children: [
              Expanded(
                  child: ExpensesSummaryCard(
                      title: AppLocalizations.of(context)!.yourTotalCost,
                      amount: spent,
                      formatter: formatter)),
              const Padding(padding: EdgeInsets.symmetric(horizontal: 10)),
              Expanded(
                  child: ExpensesSummaryCard(
                      title: AppLocalizations.of(context)!.yourBalance,
                      amount: balance,
                      formatter: formatter,
                      isBalance: true))
            ]),
            const Padding(padding: EdgeInsets.symmetric(vertical: 10)),
            const Divider()
          ]));
    });
  }
}

class ExpensesSummaryCard extends StatelessWidget {
  const ExpensesSummaryCard(
      {super.key,
      required this.title,
      required this.amount,
      required this.formatter,
      this.isBalance = false});
  final String title;
  final double amount;
  final NumberFormat formatter;
  final bool isBalance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    double smoothAmount = getReadableAmount(amount);
    Color? color;
    if (isBalance) {
      if (smoothAmount > 0) {
        color = theme.colorScheme.tertiary;
      } else if (smoothAmount < 0) {
        color = theme.colorScheme.error;
      }
    }
    String formattedAmount = formatter.format(smoothAmount);
    if (smoothAmount > 0 && isBalance) {
      formattedAmount = "+$formattedAmount";
    }
    return Card(
        child: Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(title,
                style:
                    TextStyle(fontSize: theme.textTheme.titleMedium!.fontSize)),
            Text(formattedAmount,
                textAlign: TextAlign.end,
                style: TextStyle(
                    fontSize: theme.textTheme.titleLarge!.fontSize,
                    color: color))
          ]),
    ));
  }
}
