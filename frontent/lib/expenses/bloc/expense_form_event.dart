part of 'expense_form_bloc.dart';

sealed class ExpenseFormEvent extends Equatable {
  const ExpenseFormEvent();

  @override
  List<Object?> get props => [];
}

final class ExpenseCreatePressed extends ExpenseFormEvent {}

final class ExpenseUpdatePressed extends ExpenseFormEvent {}

final class ExpenseToggleHidden extends ExpenseFormEvent {}

final class ExpenseToggleBeneficiaries extends ExpenseFormEvent {}

final class ExpenseTitleChanged extends ExpenseFormEvent {
  final String title;
  const ExpenseTitleChanged(this.title);

  @override
  List<Object> get props => [title];
}

final class ExpenseTypeChanged extends ExpenseFormEvent {
  final ExpenseType expenseType;
  const ExpenseTypeChanged(this.expenseType);

  @override
  List<Object> get props => [expenseType];
}

final class ExpenseAmountChanged extends ExpenseFormEvent {
  final double? amount;
  const ExpenseAmountChanged(this.amount);

  @override
  List<Object?> get props => [amount];
}

final class ExpenseCurrencyChanged extends ExpenseFormEvent {
  final String currency;
  final double? lastRate;
  const ExpenseCurrencyChanged(this.currency, this.lastRate);

  @override
  List<Object> get props => [currency];
}

final class ExpenseExchangeRateChanged extends ExpenseFormEvent {
  final double exchangeRate;
  const ExpenseExchangeRateChanged(this.exchangeRate);

  @override
  List<Object> get props => [exchangeRate];
}

final class ExpenseDateChanged extends ExpenseFormEvent {
  final DateTime date;
  const ExpenseDateChanged(this.date);

  @override
  List<Object> get props => [date];
}

final class ExpensePayerChanged extends ExpenseFormEvent {
  final int payerId;
  const ExpensePayerChanged(this.payerId);

  @override
  List<Object> get props => [payerId];
}

final class ExpenseBeneficiaryChanged extends ExpenseFormEvent {
  final int userId;
  final double? weight;
  final double? amount;
  const ExpenseBeneficiaryChanged(
      {required this.userId, this.weight, this.amount});

  @override
  List<Object?> get props => [userId, weight, amount];
}
