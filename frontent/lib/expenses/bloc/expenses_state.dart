part of 'expenses_bloc.dart';

class ExpensesState extends Equatable {
  const ExpensesState(
      {this.expenses = const {},
      this.status = ExpenseStatus.initial,
      this.failCounter = 0});

  final Map<int, Map<int, Expense>> expenses;
  final ExpenseStatus status;
  final int failCounter;

  @override
  List<Object> get props => [expenses, status, failCounter];

  ExpensesState copyWith(
          {Map<int, Map<int, Expense>>? expenses,
          ExpenseStatus? status,
          int? failCounter}) =>
      ExpensesState(
          expenses: expenses ?? this.expenses,
          status: status ?? this.status,
          failCounter: failCounter ?? this.failCounter);

  ExpensesState addExpense(Expense expense) => copyWith(
      expenses: Map<int, Map<int, Expense>>.of(expenses)
        ..update(
            expense.eventId,
            (eventExpenses) =>
                Map<int, Expense>.of(eventExpenses)..[expense.id] = expense,
            ifAbsent: () => {expense.id: expense}));

  ExpensesState removeExpense(int expenseId, [int? eventId]) {
    if (eventId != null) {
      if (!expenses.containsKey(eventId)) return this;
      return copyWith(
          expenses: Map<int, Map<int, Expense>>.of(expenses)
            ..update(
                eventId,
                (eventExpenses) =>
                    Map<int, Expense>.of(eventExpenses)..remove(expenseId)));
    } else {
      return copyWith(
          expenses: expenses.map((eventId, eventExpenses) =>
              eventExpenses.containsKey(expenseId)
                  ? MapEntry(eventId,
                      Map<int, Expense>.of(eventExpenses)..remove(expenseId))
                  : MapEntry(eventId, eventExpenses)));
    }
  }

  List<Expense> getVisibleExpenses(int eventId, int? userId) {
    if (!expenses.containsKey(eventId)) return [];
    final visibleExpenses = expenses[eventId]!
        .values
        .where((expense) => !expense.isHiddenTo(userId));
    return List.of(visibleExpenses)
      ..sort(((a, b) => b.date.compareTo(a.date)))
      ..toList();
  }

  Map<int, double> getBalances(int eventId) {
    final eventExpenses = expenses[eventId]?.values;
    if (eventExpenses?.isNotEmpty == true) {
      final records = getRecordsFromExpenses(eventExpenses!);
      return <int, double>{
        for (var id in records.keys)
          id: records[id]!.paid - records[id]!.spent - records[id]!.received
      };
    } else {
      return {};
    }
  }
}
