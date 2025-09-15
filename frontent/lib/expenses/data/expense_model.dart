import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:app/expenses/expenses_utils.dart';

part 'expense_model.g.dart';

enum ExpenseType {
  @JsonValue('expense')
  expense,
  @JsonValue('income')
  income,
  @JsonValue('transfer')
  transfer
}

class Transfer {
  const Transfer(this.senderId, this.receiverId, this.amount, this.currency);
  final int senderId;
  final int receiverId;
  final double amount;
  final String currency;
}

typedef ExpenseShare = ({double? weight, double? amount});

@JsonSerializable(fieldRename: FieldRename.snake)
class Expense extends Equatable {
  const Expense(
      {required this.id,
      required this.eventId,
      required this.payerId,
      required this.title,
      required this.amount,
      required this.currency,
      this.exchangeRate,
      required this.date,
      required this.expenseType,
      required this.beneficiaries,
      this.hidden = false});

  final int id;
  final int eventId;
  final int payerId;
  final String title;
  final double amount;
  final String currency;
  final double? exchangeRate; // with event currency
  final DateTime date;
  final ExpenseType expenseType;
  final bool hidden;
  @JsonKey(fromJson: _beneficiariesFromJson, toJson: _beneficiariesToJson)
  final Map<int, ExpenseShare> beneficiaries;

  double get convertedAmount => amount / (exchangeRate ?? 1);
  double get norm => expenseBeneficiaryNorm(beneficiaries.values);
  double get amountRemaining =>
      amount -
      sum([
        for (var share in beneficiaries.values)
          if (share.amount != null) share.amount!
      ]);

  @override
  List<Object?> get props => [
        id,
        eventId,
        payerId,
        title,
        amount,
        currency,
        exchangeRate,
        date,
        expenseType,
        beneficiaries,
        hidden
      ];

  factory Expense.fromJson(Map<String, dynamic> json) =>
      _$ExpenseFromJson(json);
  Map<String, dynamic> toJson() => _$ExpenseToJson(this);

  bool isHiddenTo(int? userId) =>
      hidden && payerId != userId && !beneficiaries.containsKey(userId);

  static Map<int, ExpenseShare> _beneficiariesFromJson(List<dynamic> data) =>
      <int, ExpenseShare>{
        for (var b in data)
          b['user_id']: (weight: b['weight'], amount: b['amount'])
      };

  // this is only because toJson is needed for local storage with HydratedBloc
  // and needs to revert fromJson, which is dictated by the backend
  static List<dynamic> _beneficiariesToJson(
          Map<int, ExpenseShare> beneficiaries) =>
      [
        for (var e in beneficiaries.entries)
          {'user_id': e.key, 'weight': e.value.weight, 'amount': e.value.amount}
      ];
}
