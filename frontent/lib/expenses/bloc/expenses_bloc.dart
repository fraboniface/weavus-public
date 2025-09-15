import 'package:equatable/equatable.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:app/events/events.dart';
import 'package:app/expenses/expenses.dart';
import 'package:app/general/global_sync_repository.dart';

part 'expenses_event.dart';
part 'expenses_state.dart';

class ExpensesBloc extends HydratedBloc<ExpensesEvent, ExpensesState> {
  ExpensesBloc(
      {required ExpensesRepository expensesRepository,
      required EventsRepository eventsRepository,
      required GlobalSyncRepository globalSyncRepository})
      : _globalSyncRepository = globalSyncRepository,
        _eventsRepository = eventsRepository,
        _expensesRepository = expensesRepository,
        super(const ExpensesState()) {
    on<ExpensesListenToGlobalSync>((event, emit) async {
      await emit.forEach(_globalSyncRepository.expensesStream,
          onData: (expenses) => state.copyWith(
              expenses: expenses..removeWhere((key, value) => value.isEmpty)));
    });
    on<ExpensesListenToEventSync>((event, emit) async {
      await emit.forEach(_eventsRepository.expensesStream,
          onData: (eventExpenses) {
        if (eventExpenses.value?.isEmpty ?? true) {
          return state.copyWith(
              expenses: Map<int, Map<int, Expense>>.of(state.expenses)
                ..remove(eventExpenses.key));
        } else {
          return state.copyWith(
              expenses: Map<int, Map<int, Expense>>.of(state.expenses)
                ..update(
                  eventExpenses.key,
                  (value) => eventExpenses.value!,
                  ifAbsent: () => eventExpenses.value!,
                ));
        }
      });
    });
    on<ExpensesListenToNotifications>((event, emit) async {
      await emit.forEach(_expensesRepository.expensesStream, onData: (entry) {
        if (entry.value != null) {
          return state.addExpense(entry.value!);
        } else {
          return state
              .removeExpense(entry.key)
              .copyWith(status: ExpenseStatus.deleted);
        }
      });
    });
    on<TransferMade>((event, emit) async {
      final result = await _expensesRepository.createExpense(
          eventId: event.eventId,
          payerId: event.transfer.senderId,
          title: event.title,
          amount: event.transfer.amount,
          currency: event.transfer.currency,
          date: DateTime.now(),
          expenseType: ExpenseType.transfer,
          hidden: false,
          beneficiaries: {event.transfer.receiverId: (weight: 1, amount: null)},
          stream: false);

      await result.when(
          (Expense expense) async => emit(state
              .addExpense(expense)
              .copyWith(status: ExpenseStatus.created)), (error) async {
        addError(error);
        emit(state.copyWith(
            status: ExpenseStatus.creationFailed,
            failCounter: state.failCounter + 1));
      });
    });
    on<ExpenseDeletePressed>((event, emit) async {
      final deleted = await _expensesRepository.deleteExpense(event.expenseId);
      // removal and status change are handled by ListenToNotififications
      if (!deleted) {
        emit(state.copyWith(
            status: ExpenseStatus.deleteFailed,
            failCounter: state.failCounter + 1));
      }
    });
  }

  @override
  ExpensesState fromJson(Map<String, dynamic> json) => ExpensesState(
      expenses: Map.of(json).map((key, value) => MapEntry(
              int.parse(key), <int, Expense>{
            for (var e in value.entries)
              int.parse(e.key): Expense.fromJson(e.value)
          })));

  @override
  Map<String, dynamic> toJson(ExpensesState state) => (Map.of(state.expenses)
        ..removeWhere((key, value) => value.isEmpty))
      .map((key, value) => MapEntry(key.toString(),
          value.map((key, value) => MapEntry(key.toString(), value.toJson()))));

  final ExpensesRepository _expensesRepository;
  final EventsRepository _eventsRepository;
  final GlobalSyncRepository _globalSyncRepository;
}
