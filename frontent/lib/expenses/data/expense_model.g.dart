// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'expense_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Expense _$ExpenseFromJson(Map<String, dynamic> json) => Expense(
      id: (json['id'] as num).toInt(),
      eventId: (json['event_id'] as num).toInt(),
      payerId: (json['payer_id'] as num).toInt(),
      title: json['title'] as String,
      amount: (json['amount'] as num).toDouble(),
      currency: json['currency'] as String,
      exchangeRate: (json['exchange_rate'] as num?)?.toDouble(),
      date: DateTime.parse(json['date'] as String),
      expenseType: $enumDecode(_$ExpenseTypeEnumMap, json['expense_type']),
      beneficiaries:
          Expense._beneficiariesFromJson(json['beneficiaries'] as List),
      hidden: json['hidden'] as bool? ?? false,
    );

Map<String, dynamic> _$ExpenseToJson(Expense instance) => <String, dynamic>{
      'id': instance.id,
      'event_id': instance.eventId,
      'payer_id': instance.payerId,
      'title': instance.title,
      'amount': instance.amount,
      'currency': instance.currency,
      'exchange_rate': instance.exchangeRate,
      'date': instance.date.toIso8601String(),
      'expense_type': _$ExpenseTypeEnumMap[instance.expenseType]!,
      'hidden': instance.hidden,
      'beneficiaries': Expense._beneficiariesToJson(instance.beneficiaries),
    };

const _$ExpenseTypeEnumMap = {
  ExpenseType.expense: 'expense',
  ExpenseType.income: 'income',
  ExpenseType.transfer: 'transfer',
};
