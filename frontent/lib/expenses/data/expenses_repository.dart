import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:app/backend.dart';
import 'package:app/expenses/expenses.dart';

class ExpensesRepository {
  Stream<MapEntry<int, Expense?>> get expensesStream => _controller.stream;

  void addToStream(int expenseId, Expense? expense) =>
      _controller.sink.add(MapEntry(expenseId, expense));

  Future<Result<Expense, Exception>> createExpense(
      {required int eventId,
      required int payerId,
      required String title,
      required double amount,
      required String currency,
      double? exchangeRate,
      required DateTime date,
      required ExpenseType expenseType,
      required bool hidden,
      required Map<int, ExpenseShare> beneficiaries,
      bool stream = true}) async {
    final expense = {
      'event_id': eventId,
      'payer_id': payerId,
      'title': title,
      'amount': amount,
      'currency': currency,
      if (exchangeRate != null) 'exchange_rate': exchangeRate,
      'date': date.toString(),
      'expense_type': expenseType.name,
      'hidden': hidden,
      'beneficiaries': _beneficiariesToJson(beneficiaries)
    };
    var request = http.Request("POST", uri.resolve('expense'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode(expense);

    final result = await requestWrapper(request, successCode: 201);
    return result.when((response) {
      final expenseData = safeDecode(response.bodyBytes);
      final expense = Expense.fromJson(expenseData);
      if (stream) {
        addToStream(expense.id, expense);
      }
      return Success(expense);
    }, (error) {
      return Error(error);
    });
  }

  Future<Result<Expense, Exception>> editExpense(
      {required int expenseId,
      required int payerId,
      required String title,
      required double amount,
      required String currency,
      double? exchangeRate,
      required DateTime date,
      required ExpenseType expenseType,
      required bool hidden,
      required Map<int, ExpenseShare> beneficiaries}) async {
    final expense = {
      'id': expenseId,
      'payer_id': payerId,
      'title': title,
      'amount': amount,
      'currency': currency,
      if (exchangeRate != null) 'exchange_rate': exchangeRate,
      'date': date.toString(),
      'expense_type': expenseType.name,
      'hidden': hidden,
      'beneficiaries': _beneficiariesToJson(beneficiaries)
    };
    var request = http.Request("PUT", uri.resolve('expense'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode(expense);

    final result = await requestWrapper(request, successCode: 200);
    return result.when((response) {
      final expenseData = safeDecode(response.bodyBytes);
      final expense = Expense.fromJson(expenseData);
      addToStream(expense.id, expense);
      return Success(expense);
    }, (error) {
      return Error(error);
    });
  }

  Future<bool> deleteExpense(int expenseId) async {
    var request = http.Request("DELETE", uri.resolve('expense/$expenseId'));
    final result = await requestWrapper(request, successCode: 204);
    result.whenSuccess((success) => addToStream(expenseId, null));
    return result.isSuccess();
  }

  /// We purposefully swap the source and target currencies for two reasons:
  /// 1. In most cases, eventCurrency wil be EUR, and the data on which the endpoint is based gives the rates with the EUR as source
  /// 2. People remember the rate that is > 1. With EUR, USD, and GBP as most common event currencies, this happens when that currency is source.
  Future<double?> getExchangeRate(
      {required String expenseCurrency, required String eventCurrency}) async {
    final request =
        http.Request("GET", uri.resolve('exr/$eventCurrency/$expenseCurrency'));
    final result = await requestWrapper(request);
    if (result.isSuccess()) {
      final response = result.tryGetSuccess()!;
      final data = safeDecode(response.bodyBytes);
      return data['rate'];
    }
    return null;
  }

  void dispose() {
    _controller.close();
  }

  final _controller = StreamController<MapEntry<int, Expense?>>();

  List<Map<String, dynamic>> _beneficiariesToJson(
          Map<int, ExpenseShare> beneficiaries) =>
      <Map<String, dynamic>>[
        for (var entry in beneficiaries.entries)
          {
            'user_id': entry.key,
            'weight': entry.value.weight,
            'amount': entry.value.amount
          }
      ];
}
