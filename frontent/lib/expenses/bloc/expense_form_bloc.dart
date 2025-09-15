import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import 'package:app/general/wrappers.dart';
import 'package:app/expenses/expenses.dart';
import 'package:app/users/users.dart';
import 'package:app/users_events/users_events.dart';

part 'expense_form_event.dart';
part 'expense_form_state.dart';

class ExpenseFormBloc extends Bloc<ExpenseFormEvent, ExpenseFormState> {
  ExpenseFormBloc(
      {required this.expensesRepository,
      required Iterable<UserEvent> eventUsers,
      required bool isGroup,
      required bool centralized,
      required String eventCurrency,
      Expense? expense,
      int? eventId,
      User? currentUser})
      : assert(expense != null || (eventId != null && currentUser != null)),
        _eventId = expense?.eventId ?? eventId!,
        _expenseId = expense?.id,
        super(ExpenseFormState(
            payerId: expense?.payerId ?? currentUser!.id,
            date: expense?.date ?? DateTime.now(),
            beneficiaries: <int, ExpenseShare>{
              for (var ue in eventUsers)
                ue.userId: isGroup
                    ? (weight: 1, amount: null)
                    : expense?.beneficiaries[ue.userId] ??
                        (expense != null ||
                                !((centralized && ue.isOrganizer) ||
                                    ue.participation == ParticipationStatus.yes)
                            ? (weight: 0, amount: null)
                            : (weight: 1, amount: null))
            },
            participantsIds: <int>{
              for (var ue in eventUsers)
                if (ue.isParticipant) ue.userId
            },
            title: expense?.title ?? '',
            amount: expense?.amount,
            currency: expense?.currency ?? eventCurrency,
            eventCurrency: eventCurrency,
            exchangeRate: expense?.exchangeRate,
            expenseType: expense?.expenseType ?? ExpenseType.expense,
            hidden: expense?.hidden ?? false)) {
    on<ExpenseTitleChanged>((event, emit) {
      emit(state.copyWith(title: event.title));
    });
    on<ExpenseTypeChanged>((event, emit) {
      emit(state.copyWith(expenseType: event.expenseType));
    });
    on<ExpenseAmountChanged>((event, emit) {
      emit(state.copyWith(amount: Wrapped.value(event.amount)));
    });
    on<ExpenseCurrencyChanged>((expenseEvent, emit) async {
      double? exchangeRate = expenseEvent.lastRate;
      if (exchangeRate == null &&
          expenseEvent.currency != state.eventCurrency) {
        exchangeRate = await expensesRepository.getExchangeRate(
            expenseCurrency: expenseEvent.currency,
            eventCurrency: state.eventCurrency);
      }
      emit(state.copyWith(
          currency: expenseEvent.currency,
          exchangeRate: Wrapped.value(exchangeRate)));
    });
    on<ExpenseExchangeRateChanged>((event, emit) {
      emit(state.copyWith(exchangeRate: Wrapped.value(event.exchangeRate)));
    });
    on<ExpenseDateChanged>((event, emit) {
      emit(state.copyWith(date: event.date));
    });
    on<ExpensePayerChanged>((event, emit) {
      emit(state.copyWith(payerId: event.payerId));
    });
    on<ExpenseToggleHidden>((event, emit) {
      emit(state.copyWith(hidden: !state.hidden));
    });
    on<ExpenseBeneficiaryChanged>((event, emit) {
      emit(state.copyWith(
          beneficiaries: Map.of(state.beneficiaries)
            ..[event.userId] = (weight: event.weight, amount: event.amount)));
    });
    on<ExpenseToggleBeneficiaries>((event, emit) {
      if (state.allParticipantsBenefit) {
        emit(state.copyWith(
            beneficiaries: state.beneficiaries.map(
                (key, value) => MapEntry(key, (weight: 0, amount: null)))));
      } else {
        emit(state.copyWith(
            beneficiaries: state.beneficiaries.map((key, value) =>
                state.participantsIds.contains(key)
                    ? MapEntry(key, (weight: 1, amount: null))
                    : MapEntry(key, (weight: 0, amount: null)))));
      }
    });
    on<ExpenseCreatePressed>((event, emit) async {
      emit(state.copyWith(status: ExpenseStatus.loading));
      final result = await expensesRepository.createExpense(
          eventId: _eventId,
          payerId: state.payerId,
          title: state.title,
          amount: state.amount!,
          currency: state.currency,
          exchangeRate: state.exchangeRate,
          date: state.date,
          expenseType: state.expenseType,
          hidden: state.hidden,
          beneficiaries: state.beneficiaries
            ..removeWhere((userId, share) =>
                (share.weight == 0 && share.amount == 0) ||
                (share.weight == 0 && share.amount == null) ||
                (share.weight == null && share.amount == 0) ||
                (share.weight == null && share.amount == null)));

      await result.when(
          (Expense expense) async =>
              emit(state.copyWith(status: ExpenseStatus.created)),
          (error) async {
        addError(error);
        emit(state.copyWith(
            status: ExpenseStatus.creationFailed,
            failCounter: state.failCounter + 1));
      });
    });
    on<ExpenseUpdatePressed>((event, emit) async {
      if (_expenseId == null) return;
      emit(state.copyWith(status: ExpenseStatus.loading));
      final result = await expensesRepository.editExpense(
          expenseId: _expenseId!,
          payerId: state.payerId,
          title: state.title,
          amount: state.amount!,
          currency: state.currency,
          exchangeRate: state.exchangeRate,
          date: state.date,
          expenseType: state.expenseType,
          hidden: state.hidden,
          beneficiaries: state.beneficiaries
            ..removeWhere((userId, share) =>
                (share.weight == 0 && share.amount == 0) ||
                (share.weight == 0 && share.amount == null) ||
                (share.weight == null && share.amount == 0) ||
                (share.weight == null && share.amount == null)));

      await result.when(
          (Expense expense) async =>
              emit(state.copyWith(status: ExpenseStatus.updated)),
          (error) async {
        addError(error);
        emit(state.copyWith(
            status: ExpenseStatus.updateFailed,
            failCounter: state.failCounter + 1));
      });
    });
  }

  final ExpensesRepository expensesRepository;
  final int _eventId;
  final int? _expenseId;
}
