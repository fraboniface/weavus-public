import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:app/expenses/expenses.dart';

const zeroAmountThreshold = 5e-3;

double getReadableAmount(double amount) =>
    amount.abs() > zeroAmountThreshold ? amount : 0;

NumberFormat getCurrencyFormatter(BuildContext context, String currency,
    {bool symbol = true}) {
  final locale = Localizations.localeOf(context).toString();
  final factory = symbol ? NumberFormat.simpleCurrency : NumberFormat.currency;
  return factory(name: currency, locale: locale);
}

IconData getCurrencyIcon(String currencyCode) {
  switch (currencyCode) {
    case 'EUR':
      return Icons.euro;
    case 'GBP':
      return Icons.currency_pound;
    case 'JPY':
      return Icons.currency_yen;
    case 'CNY':
      return Icons.currency_yuan;
    case 'INR':
      return Icons.currency_rupee;
    case 'RUB':
      return Icons.currency_ruble;
    default:
      return Icons.attach_money;
  }
}

double sum(Iterable<double> it) =>
    it.isNotEmpty ? it.reduce((a, b) => a + b) : 0;

double expenseBeneficiaryNorm(Iterable<ExpenseShare> shares) => sum([
      for (var share in shares)
        if (share.amount == null && share.weight != null) share.weight!
    ]);

/// Returns a map userId -> record, where each record contains:
/// - paid: total amount paid by the user
/// - spent: total amount spent to the benefit of the user (excluding transfers)
/// - received : total amount received by the user in transfers
///
/// All amounts are converted using the expense's echange rate (if defined).
///
/// spent corresponds to the user's budget/cost.
/// The user's balance is equal to paid - spent - received.
Map<int, ({double paid, double spent, double received})> getRecordsFromExpenses(
    Iterable<Expense> expenses) {
  Map<int, double> paid = {};
  Map<int, double> spent = {};
  Map<int, double> received = {};

  double newSpent;
  Map<int, double> mapToUpdate;
  bool isIncome;
  double amount;
  for (Expense expense in expenses) {
    isIncome = expense.expenseType == ExpenseType.income;
    amount = expense.convertedAmount;
    paid.update(
        expense.payerId, (value) => value + (isIncome ? -amount : amount),
        ifAbsent: () => isIncome ? -amount : amount);

    for (var entry in expense.beneficiaries.entries) {
      newSpent = entry.value.amount ??
          expense.amountRemaining * (entry.value.weight ?? 0) / expense.norm;
      if (expense.exchangeRate != null) newSpent /= expense.exchangeRate!;
      if (isIncome) newSpent *= -1;
      mapToUpdate =
          expense.expenseType == ExpenseType.transfer ? received : spent;
      mapToUpdate.update(entry.key, (value) => value + newSpent,
          ifAbsent: () => newSpent);
    }
  }
  final allIds =
      paid.keys.toSet().union(spent.keys.toSet()).union(received.keys.toSet());
  final records = <int, ({double paid, double spent, double received})>{
    for (var id in allIds)
      id: (
        paid: paid[id] ?? 0,
        spent: spent[id] ?? 0,
        received: received[id] ?? 0
      )
  };
  return records;
}

List<Transfer> getOptimalTransfers(
    Map<int, double> balances, String eventCurrency) {
  Map<int, double> balancesCopy = Map.of(balances);

  final transfers = <Transfer>[];
  int debtor;
  int creditor;
  double diff;
  double amount;

  while (true) {
    debtor = getDebtor(balancesCopy);
    if (balancesCopy[debtor]!.abs() < zeroAmountThreshold) return transfers;
    creditor = getCreditor(balancesCopy);
    diff = balancesCopy[debtor]! + balancesCopy[creditor]!;
    amount = diff > 0 ? -balancesCopy[debtor]! : balancesCopy[creditor]!;
    transfers.add(Transfer(debtor, creditor, amount, eventCurrency));
    balancesCopy[debtor] = balancesCopy[debtor]! + amount;
    balancesCopy[creditor] = balancesCopy[creditor]! - amount;
  }
}

int getDebtor(Map<int, double> balances) {
  double min = double.maxFinite;
  int? argmin;
  for (var entry in balances.entries) {
    if (entry.value < min) {
      argmin = entry.key;
      min = entry.value;
    }
  }
  return argmin!;
}

int getCreditor(Map<int, double> balances) {
  double max = -double.maxFinite;
  int? argmax;
  for (var entry in balances.entries) {
    if (entry.value > max) {
      argmax = entry.key;
      max = entry.value;
    }
  }
  return argmax!;
}
