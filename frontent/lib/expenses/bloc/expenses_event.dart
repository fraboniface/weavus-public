part of 'expenses_bloc.dart';

sealed class ExpensesEvent extends Equatable {
  const ExpensesEvent();

  @override
  List<Object> get props => [];
}

final class ExpensesListenToGlobalSync extends ExpensesEvent {}

final class ExpensesListenToEventSync extends ExpensesEvent {}

final class ExpensesListenToNotifications extends ExpensesEvent {}

final class TransferMade extends ExpensesEvent {
  const TransferMade(
      {required this.eventId, required this.title, required this.transfer});

  final int eventId;
  final String title;
  final Transfer transfer;

  @override
  List<Object> get props => [eventId, title, transfer];
}

final class ExpenseDeletePressed extends ExpensesEvent {
  final int expenseId;
  const ExpenseDeletePressed({required this.expenseId});
}
