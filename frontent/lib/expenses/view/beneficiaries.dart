import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import 'package:app/expenses/expenses.dart';
import 'package:app/extensions.dart';
import 'package:app/users_events/users_events.dart';
import 'package:app/utils.dart';

class BeneficiariesView extends StatelessWidget {
  const BeneficiariesView(
      {super.key,
      required this.amount,
      required this.currency,
      required this.eventCurrency,
      required this.beneficiaries});
  final double amount;
  final String currency;
  final String eventCurrency;
  final Map<int, ExpenseShare> beneficiaries;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    final formatter = getCurrencyFormatter(context, currency,
        symbol: currency == eventCurrency);
    final norm = expenseBeneficiaryNorm(beneficiaries.values);
    final amountRemaining = amount -
        sum([
          for (var share in beneficiaries.values)
            if (share.amount != null) share.amount!
        ]);
    final beneficiariesIds = beneficiaries.keys.toList()
      ..sort(
          (a, b) => getUserName(context, a).compareTo(getUserName(context, b)));
    return SliverList.builder(
        itemCount: beneficiaries.length,
        itemBuilder: (context, index) {
          final userId = beneficiariesIds[index];
          final String name = getUserName(context, userId);
          final ExpenseShare share = beneficiaries[userId]!;
          final double spent =
              share.amount ?? amountRemaining * (share.weight ?? 0) / norm;
          return ListTile(
              contentPadding: const EdgeInsets.all(0),
              title: Text(name, style: style),
              trailing: Text(formatter.format(spent), style: style));
        });
  }
}

class BeneficiariesEdit extends StatelessWidget {
  const BeneficiariesEdit({
    super.key,
    required this.eventUsers,
    required this.isGroup,
    required this.centralized,
  });
  final List<UserEvent> eventUsers;
  final bool isGroup;
  final bool centralized;

  @override
  Widget build(BuildContext context) {
    late List<UserEvent> organizers;
    late Iterable<UserEvent> invited;
    if (centralized) {
      organizers = sortByName(
          context, eventUsers.where((ue) => ue.isOrganizer).toList());
      invited = eventUsers.where((ue) => !ue.isOrganizer);
    } else {
      organizers = [];
      invited = eventUsers;
    }

    final participants = sortByName(
        context,
        invited
            .where((ue) => ue.participation == ParticipationStatus.yes)
            .toList());
    final maybes = sortByName(
        context,
        invited
            .where((ue) => ue.participation == ParticipationStatus.maybe)
            .toList());
    final noReply = sortByName(
        context,
        invited
            .where((ue) => ue.participation == ParticipationStatus.initial)
            .toList());
    final notGoing = sortByName(
        context,
        invited
            .where((ue) => ue.participation == ParticipationStatus.no)
            .toList());
    final orderedEventUsers =
        organizers + participants + maybes + noReply + notGoing;
    return BlocBuilder<ExpenseFormBloc, ExpenseFormState>(
        buildWhen: (previous, current) =>
            (previous.beneficiaries != current.beneficiaries) ||
            (previous.amount != current.amount) ||
            (previous.currency != current.currency),
        builder: (context, state) {
          return SliverList.builder(
              itemCount: orderedEventUsers.length,
              itemBuilder: (context, index) {
                final UserEvent ue = orderedEventUsers[index];
                return BeneficiaryEdit(
                    isGroup: isGroup,
                    centralized: centralized,
                    userId: ue.userId,
                    userEvent: ue,
                    share: state.beneficiaries[ue.userId] ??
                        (weight: 0, amount: null),
                    amount: state.amount,
                    currency: state.currency,
                    norm: state.norm,
                    amountRemaining: state.amountRemaining);
              });
        });
  }

  List<UserEvent> sortByName(
          BuildContext context, List<UserEvent> userEvents) =>
      userEvents
        ..sort((a, b) => getUserName(context, a.userId)
            .diacriticCompareTo(getUserName(context, b.userId)));
}

class BeneficiaryEdit extends StatefulWidget {
  const BeneficiaryEdit(
      {super.key,
      required this.isGroup,
      required this.centralized,
      required this.userId,
      required this.userEvent,
      required this.share,
      required this.amount,
      required this.currency,
      required this.norm,
      required this.amountRemaining});

  final bool isGroup;
  final bool centralized;
  final int userId;
  final UserEvent userEvent;
  final ExpenseShare share;
  final double? amount;
  final String currency;
  final double norm;
  final double? amountRemaining;

  @override
  State<BeneficiaryEdit> createState() => _BeneficiaryEditState();
}

class _BeneficiaryEditState extends State<BeneficiaryEdit> {
  final _weightController = TextEditingController();
  final _spentController = TextEditingController();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.share.amount != null) {
      _spentController.text =
          _amountToString(widget.share.amount!, addZeros: true);
    } else if (widget.share.weight != null) {
      _weightController.text = _amountToString(widget.share.weight!);
      String spentString = '';
      if (widget.norm > 0) {
        double spent = widget.amountRemaining != null
            ? widget.amountRemaining! * (widget.share.weight ?? 0) / widget.norm
            : 0;
        spentString = _amountToString(spent, addZeros: true);
      }
      _spentController.text = spentString;
    }
  }

  @override
  void dispose() {
    _weightController.dispose();
    _spentController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final checked = (widget.share.weight != null && widget.share.weight != 0) ||
        (widget.share.amount != null && widget.share.amount != 0);
    return BlocListener<ExpenseFormBloc, ExpenseFormState>(
        listener: (context, state) {
          final share =
              state.beneficiaries[widget.userId] ?? (weight: 0, amount: null);

          if (share.amount != null) {
            _weightController.text = '';
            _spentController.text =
                _amountToString(share.amount!, addZeros: true);
            return;
          }

          if (share.weight == null) {
            _weightController.text = '';
            _spentController.text = '';
            return;
          }

          _weightController.text = share.weight == share.weight!.roundToDouble()
              ? share.weight!.round().toString()
              : ((share.weight! * 100).round() / 100).toString();

          double spent = 0;
          if (state.norm != 0) {
            spent = state.amountRemaining != null
                ? state.amountRemaining! * share.weight! / state.norm
                : 0;
          }
          _spentController.text = _amountToString(spent, addZeros: true);
        },
        child: Row(children: [
          // Reverts the ColorSwap of the parent widget for this checkbox
          widget.isGroup
              ? Checkbox(
                  value: checked,
                  onChanged: (selected) {
                    context.read<ExpenseFormBloc>().add(
                        ExpenseBeneficiaryChanged(
                            userId: widget.userId, weight: selected! ? 1 : 0));
                  })
              : Theme(
                  data: theme.copyWith(
                      colorScheme: colors.copyWith(
                          primary: colors.secondary,
                          onPrimary: colors.onSecondary)),
                  child: ParticipationColoredCheckbox(
                    userId: widget.userId,
                    checked: checked,
                    userEvent: widget.userEvent,
                    centralized: widget.centralized,
                  ),
                ),
          Expanded(flex: 3, child: Text(getUserName(context, widget.userId))),
          const Padding(padding: EdgeInsets.only(left: 20)),
          Expanded(
              child: TextField(
                  controller: _weightController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  textAlign: TextAlign.center,
                  onTapOutside: (_) => FocusScope.of(context).unfocus(),
                  onChanged: (_) {
                    _timer?.cancel();
                    _timer =
                        Timer(const Duration(milliseconds: 500), _updateWeight);
                  })),
          const Padding(padding: EdgeInsets.only(left: 20)),
          Expanded(
              flex: 2,
              child: FocusScope(
                  onFocusChange: (focus) => _updateSpent(focus),
                  child: TextField(
                      controller: _spentController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      textAlign: TextAlign.end,
                      onTap: () => _spentController.clear(),
                      onTapOutside: (_) => FocusScope.of(context).unfocus(),
                      onEditingComplete: _updateSpent))),
          Text(
              NumberFormat.simpleCurrency(name: widget.currency).currencySymbol,
              style: Theme.of(context).textTheme.bodyLarge)
        ]));
  }

  void _updateWeight() {
    context.read<ExpenseFormBloc>().add(ExpenseBeneficiaryChanged(
        userId: widget.userId,
        weight:
            double.tryParse(_weightController.text.replaceAll(',', '.')) ?? 0));
  }

  void _updateSpent([bool focus = false]) {
    if (focus || widget.amount == null || widget.amount == 0) return;
    final newAmount =
        double.tryParse(_spentController.text.replaceAll(',', '.'));
    if (newAmount != null) {
      context.read<ExpenseFormBloc>().add(
          ExpenseBeneficiaryChanged(userId: widget.userId, amount: newAmount));
    } else {
      context
          .read<ExpenseFormBloc>()
          .add(ExpenseBeneficiaryChanged(userId: widget.userId, weight: 0));
    }
  }

  String _amountToString(double amount, {bool addZeros = false}) {
    if (amount.roundToDouble() == amount) {
      return amount.round().toString();
    }
    amount = (amount * 100).round() / 100;
    String s = amount.toString();
    if (addZeros) {
      if (s.split('.')[1].length < 2) {
        s += '0';
      }
    }
    return s;
  }
}

class ParticipationColoredCheckbox extends StatelessWidget {
  const ParticipationColoredCheckbox({
    super.key,
    required this.userId,
    required this.checked,
    required this.userEvent,
    required this.centralized,
  });
  final int userId;
  final bool checked;
  final UserEvent userEvent;
  final bool centralized;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    late final Color fillColor;
    late final Color checkColor;
    if (centralized & userEvent.isOrganizer) {
      fillColor = colors.primary;
      checkColor = colors.onPrimary;
    } else {
      switch (userEvent.participation) {
        case ParticipationStatus.yes:
          fillColor = colors.tertiaryContainer;
          checkColor = colors.onTertiaryContainer;
          break;
        case ParticipationStatus.no:
          fillColor = colors.errorContainer;
          checkColor = colors.onErrorContainer;
          break;
        case ParticipationStatus.maybe:
          fillColor = colors.secondaryContainer;
          checkColor = colors.onSecondaryContainer;
          break;
        case ParticipationStatus.initial:
          fillColor = colors.surface;
          checkColor = colors.onSurface;
          break;
      }
    }
    return Checkbox(
        fillColor: WidgetStatePropertyAll(fillColor),
        checkColor: checkColor,
        value: checked,
        onChanged: (selected) {
          context.read<ExpenseFormBloc>().add(ExpenseBeneficiaryChanged(
              userId: userId, weight: selected! ? 1 : 0));
        });
  }
}
