import 'package:flutter/material.dart';
import '../services/api_service.dart';

class BudgetProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  Map<String, double> _budgets = {};
  double _totalBudget = 0;
  String _currentMonth = '';
  bool _loading = false;

  Map<String, double> get budgets => _budgets;
  double get totalBudget => _totalBudget;
  String get currentMonth => _currentMonth;
  bool get loading => _loading;

  String _monthKey(int year, int month) =>
      '$year-${month.toString().padLeft(2, '0')}';

  void setUserId(int? userId) {
    _api.setUserId(userId);
  }

  Future<void> loadBudgets(int year, int month) async {
    _currentMonth = _monthKey(year, month);
    _loading = true;
    notifyListeners();

    try {
      final result = await _api.getBudget(_currentMonth);
      if (result['code'] == 200 && result['data'] != null) {
        final data = result['data'];
        _totalBudget = (data['total'] as num?)?.toDouble() ?? 0;
        _budgets = {};
        if (data['categories'] != null) {
          (data['categories'] as Map<String, dynamic>).forEach((k, v) {
            _budgets[k] = (v as num).toDouble();
          });
        }
      }
    } catch (_) {}

    _loading = false;
    notifyListeners();
  }

  double? getCategoryBudget(int categoryId) {
    return _budgets[categoryId.toString()];
  }

  Future<void> setTotalBudget(double amount) async {
    _totalBudget = amount;
    notifyListeners();

    try {
      await _api.setBudget(amount: amount, month: _currentMonth);
    } catch (_) {}
  }

  Future<void> setCategoryBudget(int categoryId, double amount) async {
    _budgets[categoryId.toString()] = amount;
    notifyListeners();

    try {
      await _api.setBudget(categoryId: categoryId, amount: amount, month: _currentMonth);
    } catch (_) {}
  }

  Future<void> removeCategoryBudget(int categoryId) async {
    _budgets.remove(categoryId.toString());
    notifyListeners();

    try {
      await _api.setBudget(categoryId: categoryId, amount: 0, month: _currentMonth);
    } catch (_) {}
  }
}
