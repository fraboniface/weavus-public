part of 'expense_form_bloc.dart';

enum ExpenseStatus {
  initial,
  loading,
  created,
  creationFailed,
  updated,
  updateFailed,
  deleted,
  deleteFailed
}

class ExpenseFormState extends Equatable {
  const ExpenseFormState(
      {required this.title,
      required this.amount,
      required this.currency,
      required this.eventCurrency,
      this.exchangeRate,
      required this.payerId,
      required this.beneficiaries,
      required this.participantsIds,
      required this.date,
      required this.expenseType,
      required this.hidden,
      this.status = ExpenseStatus.initial,
      this.failCounter = 0});

  final String title;
  final double? amount;
  final String currency;
  final String eventCurrency;
  final double? exchangeRate;
  final DateTime date;
  final int payerId;
  final ExpenseType expenseType;
  final bool hidden;
  final Map<int, ExpenseShare> beneficiaries;
  final Set<int> participantsIds; // this one is fixed
  final ExpenseStatus status;
  final int failCounter;

  double get norm => expenseBeneficiaryNorm(beneficiaries.values);
  double? get amountRemaining => amount == null
      ? null
      : amount! -
          sum([
            for (var share in beneficiaries.values)
              if (share.amount != null) share.amount!
          ]);
  //bool get allBenefit => beneficiaries.values.every((weight) => weight != 0);
  bool get allParticipantsBenefit => <int>{
        for (var entry in beneficiaries.entries)
          if ((entry.value.weight != null && entry.value.weight != 0) ||
              (entry.value.amount != null && entry.value.amount != 0))
            entry.key
      }.containsAll(participantsIds);

  @override
  List<Object?> get props => [
        title,
        amount,
        currency,
        exchangeRate,
        date,
        payerId,
        expenseType,
        hidden,
        beneficiaries,
        status,
        failCounter
      ];

  ExpenseFormState copyWith(
          {String? title,
          Wrapped<double?>? amount,
          String? currency,
          Wrapped<double?>? exchangeRate,
          DateTime? date,
          int? payerId,
          ExpenseType? expenseType,
          bool? hidden,
          Map<int, ExpenseShare>? beneficiaries,
          ExpenseStatus? status,
          int? failCounter}) =>
      ExpenseFormState(
          title: title ?? this.title,
          amount: amount != null ? amount.value : this.amount,
          currency: currency ?? this.currency,
          eventCurrency: eventCurrency,
          exchangeRate:
              exchangeRate != null ? exchangeRate.value : this.exchangeRate,
          date: date ?? this.date,
          payerId: payerId ?? this.payerId,
          expenseType: expenseType ?? this.expenseType,
          hidden: hidden ?? this.hidden,
          beneficiaries: beneficiaries ?? this.beneficiaries,
          participantsIds: participantsIds,
          status: status ?? this.status,
          failCounter: failCounter ?? this.failCounter);
}
