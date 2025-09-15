import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_emoji/flutter_emoji.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'package:app/events/events.dart';
import 'package:app/expenses/expenses.dart';
import 'package:app/extensions.dart';
import 'package:app/users/users.dart';
import 'package:app/users_events/users_events.dart';
import 'package:app/utils.dart';

class TransfersList extends StatelessWidget {
  const TransfersList({super.key, required this.eventId});
  final int eventId;

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    final int? currentUserId = context.read<UsersBloc>().userId;
    final eventCurrency =
        context.read<EventsBloc>().state.events[eventId]!.currency;
    final String arrow = EmojiParser().get('arrow_right').code;
    return BlocSelector<ExpensesBloc, ExpensesState, Map<int, double>>(
        selector: (state) => state.getBalances(eventId),
        builder: (context, balances) {
          final defaultWidget = SliverToBoxAdapter(
              child: Text(localization.accountsBalanced,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge));
          if (balances.isEmpty) return defaultWidget;
          final transfers = getOptimalTransfers(balances, eventCurrency);
          if (transfers.isEmpty) return defaultWidget;
          transfers.sort((a, b) {
            int eval(Transfer t) =>
                boolToInt(t.senderId == currentUserId) +
                boolToInt(t.receiverId == currentUserId);
            return eval(b).compareTo(eval(a));
          });
          return SliverList.builder(
              itemCount: transfers.length,
              itemBuilder: (context, index) {
                final transfer = transfers[index];
                final formatter =
                    getCurrencyFormatter(context, transfer.currency);
                final amountString = formatter.format(transfer.amount);
                final senderName = getUserName(context, transfer.senderId);
                final receiverName = getUserName(context, transfer.receiverId);
                return Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                    child: Row(children: [
                      Expanded(
                          child: Text('$senderName\n$arrow $receiverName',
                              style: Theme.of(context).textTheme.bodyLarge)),
                      Text(amountString,
                          style: Theme.of(context).textTheme.titleMedium),
                      IconButton(
                        onPressed: () => showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                                  title: Text(localization.createThisTransfer),
                                  content: Text(localization.transferString(
                                      senderName, receiverName, amountString)),
                                  actions: [
                                    TextButton(
                                        onPressed: () => Navigator.pop(context),
                                        child: Text(localization.cancel)),
                                    TextButton(
                                        onPressed: () {
                                          context.read<ExpensesBloc>().add(
                                              TransferMade(
                                                  eventId: eventId,
                                                  title: localization
                                                      .transferTitle,
                                                  transfer: transfer));
                                          Navigator.pop(context);
                                        },
                                        child: Text(localization.create))
                                  ],
                                )),
                        icon: Icon(
                          Icons.add,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      )
                    ]));
              });
        });
  }
}

class BalancesList extends StatelessWidget {
  const BalancesList({super.key, required this.eventId});
  final int eventId;

  @override
  Widget build(BuildContext context) {
    final eventCurrency =
        context.read<EventsBloc>().state.events[eventId]!.currency;
    return Builder(builder: (context) {
      final balances = context.select<ExpensesBloc, Map<int, double>>(
          (bloc) => bloc.state.getBalances(eventId));
      List<int> usersIds = context.select<UsersEventsBloc, List<int>>(
          (bloc) => bloc.state.allParticipants(eventId));
      usersIds = usersIds.toSet().union(balances.keys.toSet()).toList();
      usersIds.sort((a, b) =>
          getUserName(context, a).diacriticCompareTo(getUserName(context, b)));
      double maxVal = balances.isEmpty
          ? 1 // value doesn't matter as long as not 0
          : balances.values.reduce((a, b) => max(a.abs(), b.abs()));
      if (maxVal == 0) {
        maxVal = 1;
      }
      return SliverList.separated(
          itemCount: usersIds.length,
          separatorBuilder: (context, index) =>
              const Divider(height: 0, thickness: 0, indent: 10, endIndent: 10),
          itemBuilder: (context, index) {
            final int userId = usersIds[index];
            final double balance = balances[userId] ?? 0;
            final String name = getUserName(context, userId);
            final bool isCurrentUser =
                userId == context.read<UsersBloc>().state.currentUser?.id;
            return Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: UserBalance(
                    balance: balance,
                    max: maxVal,
                    name: name,
                    eventCurrency: eventCurrency,
                    isCurrentUser: isCurrentUser));
          });
    });
  }
}

class UserBalance extends StatelessWidget {
  const UserBalance(
      {super.key,
      required this.balance,
      required this.max,
      required this.name,
      required this.eventCurrency,
      required this.isCurrentUser});
  final double balance;
  final double max;
  final String name;
  final String eventCurrency;
  final bool isCurrentUser;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final formatter = getCurrencyFormatter(context, eventCurrency);
    final double screenWidth = MediaQuery.of(context).size.width;
    final double maxWidth = screenWidth * 0.4;
    final double boxWidth = maxWidth * balance.abs() / max;
    TextStyle? style = Theme.of(context).textTheme.bodyLarge;
    if (style != null && isCurrentUser) {
      style = style.copyWith(fontWeight: FontWeight.bold);
    }
    const double padding = 10;
    const double barHeight = 40;
    final smoothBalance = getReadableAmount(balance);
    final balanceString = formatter.format(smoothBalance);
    if (smoothBalance == 0) {
      return Row(children: [
        SizedBox(
            width: screenWidth / 2,
            child: Padding(
                padding: const EdgeInsets.only(right: padding),
                child: Text(name, textAlign: TextAlign.end, style: style))),
        Stack(alignment: Alignment.centerLeft, children: [
          SizedBox(width: boxWidth, height: barHeight),
          Padding(
              padding: const EdgeInsets.only(left: padding),
              child: Text(formatter.format(0), style: style))
        ]),
      ]);
    } else if (smoothBalance > 0) {
      return Row(children: [
        SizedBox(
            width: screenWidth / 2,
            child: Padding(
                padding: const EdgeInsets.only(right: padding),
                child: Text(name, textAlign: TextAlign.end, style: style))),
        Stack(alignment: Alignment.centerLeft, children: [
          SizedBox(
              width: boxWidth,
              height: barHeight,
              child: ColoredBox(color: colors.tertiaryContainer)),
          Padding(
              padding: const EdgeInsets.only(left: padding),
              child: Text(balanceString,
                  style: style?.copyWith(color: colors.tertiary)))
        ]),
      ]);
    } else {
      return Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        Stack(alignment: Alignment.centerRight, children: [
          SizedBox(
              width: boxWidth,
              height: barHeight,
              child: ColoredBox(color: colors.errorContainer)),
          Padding(
              padding: const EdgeInsets.only(right: padding),
              child: Text(balanceString,
                  style: style?.copyWith(color: colors.error)))
        ]),
        SizedBox(
            width: screenWidth / 2,
            child: Padding(
                padding: const EdgeInsets.only(left: padding),
                child: Text(name, style: style))),
      ]);
    }
  }
}
