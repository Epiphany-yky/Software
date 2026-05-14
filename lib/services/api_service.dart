import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/transaction.dart';

class ApiService {
  static const String baseUrl = 'http://106.14.56.11';

  int? _userId;

  void setUserId(int? userId) {
    _userId = userId;
  }

  Map<String, dynamic> _withUserId(Map<String, dynamic> body) {
    if (_userId != null) {
      body['user_id'] = _userId;
    }
    return body;
  }

  Future<Map<String, dynamic>> login(String username, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/login.php'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'username': username,
        'password': password,
      }),
    );
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> register(
      String username, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/register.php'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'username': username,
        'password': password,
      }),
    );
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createTransaction(Transaction t) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/transaction/create.php'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(_withUserId(t.toJson())),
    );
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateTransaction(Transaction t) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/transaction/update.php'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(_withUserId(t.toJson())),
    );
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> deleteTransaction(int id) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/transaction/delete.php'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(_withUserId({'id': id})),
    );
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<List<Transaction>> fetchTransactions({
    DateTime? startDate,
    DateTime? endDate,
    TransactionType? type,
    int? categoryId,
    String? keyword,
  }) async {
    final body = <String, dynamic>{};
    if (startDate != null) body['start_date'] = startDate.toIso8601String().split('T')[0];
    if (endDate != null) body['end_date'] = endDate.toIso8601String().split('T')[0];
    if (type != null) body['type'] = type.index;
    if (categoryId != null) body['category_id'] = categoryId;
    if (keyword != null && keyword.isNotEmpty) body['keyword'] = keyword;

    final response = await http.post(
      Uri.parse('$baseUrl/api/transaction/list.php'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(_withUserId(body)),
    );
    final data = jsonDecode(response.body);
    if (data['code'] == 200 && data['data'] != null) {
      final list = (data['data'] as List)
          .map((j) => Transaction.fromJson(j as Map<String, dynamic>))
          .toList();
      debugPrint('fetchTransactions: received ${list.length} records from server');
      return list;
    }
    debugPrint('fetchTransactions: server returned code=${data['code']}, message=${data['message']}');
    return [];
  }

  Future<void> syncTransactions(List<Transaction> transactions) async {
    await http.post(
      Uri.parse('$baseUrl/api/transaction/sync.php'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(_withUserId({
        'transactions': transactions.map((t) => t.toJson()).toList(),
      })),
    );
  }

  Future<Map<String, dynamic>> setBudget({int? categoryId, required double amount, required String month}) async {
    final body = <String, dynamic>{
      'month': month,
      'amount': amount,
    };
    if (categoryId != null) body['category_id'] = categoryId;

    final response = await http.post(
      Uri.parse('$baseUrl/api/budget/set.php'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(_withUserId(body)),
    );
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getBudget(String month) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/budget/get.php'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(_withUserId({'month': month})),
    );
    return jsonDecode(response.body) as Map<String, dynamic>;
  }
}
