import 'package:flutter/material.dart';
import '../models/transaction.dart';
import '../models/category.dart';
import '../services/database_service.dart';
import '../services/api_service.dart';

class TransactionProvider extends ChangeNotifier {
  final DatabaseService _db = DatabaseService();
  final ApiService _api = ApiService();

  void setUserId(int? userId) {
    _api.setUserId(userId);
  }

  List<Transaction> _transactions = [];
  List<Category> _categories = [];
  bool _loading = false;
  int _pendingCount = 0;

  double _monthlyIncome = 0;
  double _monthlyExpense = 0;
  Map<int, double> _expenseBreakdown = {};
  Map<int, double> _incomeBreakdown = {};
  List<Map<String, dynamic>> _dailyStats = [];
  List<Map<String, dynamic>> _monthlyTrend = [];

  List<Transaction> get transactions => _transactions;
  List<Category> get categories => _categories;
  bool get loading => _loading;
  int get pendingCount => _pendingCount;
  bool get hasPending => _pendingCount > 0;
  double get monthlyIncome => _monthlyIncome;
  double get monthlyExpense => _monthlyExpense;
  double get monthlyBalance => _monthlyIncome - _monthlyExpense;
  Map<int, double> get expenseBreakdown => _expenseBreakdown;
  Map<int, double> get incomeBreakdown => _incomeBreakdown;
  List<Map<String, dynamic>> get dailyStats => _dailyStats;
  List<Map<String, dynamic>> get monthlyTrend => _monthlyTrend;

  List<Category> get expenseCategories =>
      _categories.where((c) => c.type == TransactionType.expense).toList();
  List<Category> get incomeCategories =>
      _categories.where((c) => c.type == TransactionType.income).toList();

  Future<void> init() async {
    _categories = await _db.getCategories();
    notifyListeners();
  }

  // ====== CRUD (本地优先 + 云端跟进) ======

  Future<bool> addTransaction(Transaction t) async {
    // 1. 先写本地(pending_create)
    final local = t.copyWith(syncStatus: SyncStatus.pending_create);
    final localId = await _db.insertTransaction(local);
    final saved = local.copyWith(id: localId);
    _transactions.insert(0, saved);
    _computeStats(DateTime.now().year, DateTime.now().month);
    _updatePendingCount();
    notifyListeners();

    // 2. 尝试上传云端
    try {
      final result = await _api.createTransaction(t);
      if (result['code'] == 200 && result['data'] != null) {
        final serverId = result['data']['id'] as int;
        await _db.markSynced(localId, serverId);
        // 更新内存
        final idx = _transactions.indexWhere((tx) => tx.id == localId);
        if (idx != -1) {
          _transactions[idx] = _transactions[idx].copyWith(
            serverId: serverId,
            syncStatus: SyncStatus.synced,
          );
        }
        _updatePendingCount();
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('addTransaction API failed: $e');
    }

    return false;
  }

  Future<bool> updateTransaction(Transaction t) async {
    // 1. 先写本地(pending_update)
    final local = t.copyWith(syncStatus: SyncStatus.pending_update);
    await _db.updateTransaction(local);
    final idx = _transactions.indexWhere((tx) => tx.id == t.id);
    if (idx != -1) _transactions[idx] = local;
    _computeStats(DateTime.now().year, DateTime.now().month);
    _updatePendingCount();
    notifyListeners();

    // 2. 尝试上传云端
    if (t.serverId != null) {
      try {
        final result = await _api.updateTransaction(t);
        if (result['code'] == 200) {
          final synced = local.copyWith(syncStatus: SyncStatus.synced);
          await _db.updateTransaction(synced);
          final idx2 = _transactions.indexWhere((tx) => tx.id == t.id);
          if (idx2 != -1) _transactions[idx2] = synced;
          _updatePendingCount();
          notifyListeners();
          return true;
        }
      } catch (e) { debugPrint('updateTransaction API failed: $e'); }
    }
    return false;
  }

  Future<bool> deleteTransaction(int id) async {
    final tx = _transactions.firstWhere((t) => t.id == id);

    // 1. 先从内存移除
    _transactions.removeWhere((t) => t.id == id);
    _computeStats(DateTime.now().year, DateTime.now().month);
    notifyListeners();

    // 2. 本地软删除
    await _db.softDeleteTransaction(id);
    _updatePendingCount();
    notifyListeners();

    // 3. 尝试云端删除
    if (tx.serverId != null) {
      try {
        final result = await _api.deleteTransaction(tx.serverId!);
        if (result['code'] == 200) {
          await _db.hardDeleteTransaction(id);
          _updatePendingCount();
          notifyListeners();
          return true;
        }
      } catch (e) { debugPrint('deleteTransaction API failed: $e'); }
    } else {
      // 离线创建的，没有serverId，直接本地删掉就行
      await _db.hardDeleteTransaction(id);
      _updatePendingCount();
      notifyListeners();
      return true;
    }
    return false;
  }

  // ====== 拉取（从本地DB） ======

  Future<void> loadTransactions({
    DateTime? startDate,
    DateTime? endDate,
    TransactionType? type,
    int? categoryId,
    String? keyword,
  }) async {
    _transactions = await _db.getTransactions(
      startDate: startDate,
      endDate: endDate,
      type: type,
      categoryId: categoryId,
      keyword: keyword,
    );
    notifyListeners();
  }

  // ====== 同步 ======

  // ====== 同步 ======

  /// 从云端拉取数据到本地（用于初次安装/换设备时恢复数据）
  Future<void> pullFromCloud() async {
    try {
      final cloudData = await _api.fetchTransactions();
      if (cloudData.isNotEmpty) {
        await _mergeCloudData(cloudData);
        await loadTransactions();
        _computeStats(DateTime.now().year, DateTime.now().month);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('pullFromCloud failed: $e');
    }
  }

  Future<void> syncPending() async {
    final pending = await _db.getPendingTransactions();

    if (pending.isNotEmpty) {
      // 先处理 pending_create（要先拿到server_id，后续update/delete才能用）
      final creates = pending.where((t) => t.syncStatus == SyncStatus.pending_create);
      for (final t in creates) {
        try {
          final result = await _api.createTransaction(t);
          if (result['code'] == 200 && result['data'] != null) {
            final serverId = result['data']['id'] as int;
            await _db.markSynced(t.id!, serverId);
          }
        } catch (e) {
          debugPrint('syncPending create failed: $e');
          break;
        }
      }

      // pending_update
      final updates = pending.where((t) => t.syncStatus == SyncStatus.pending_update && t.serverId != null);
      for (final t in updates) {
        try {
          final result = await _api.updateTransaction(t);
          if (result['code'] == 200) {
            final synced = t.copyWith(syncStatus: SyncStatus.synced);
            await _db.updateTransaction(synced);
          }
        } catch (e) {
          debugPrint('syncPending update failed: $e');
          break;
        }
      }

      // pending_delete
      final deletes = pending.where((t) => t.syncStatus == SyncStatus.pending_delete && t.serverId != null);
      for (final t in deletes) {
        try {
          final result = await _api.deleteTransaction(t.serverId!);
          if (result['code'] == 200) {
            await _db.hardDeleteTransaction(t.id!);
          }
        } catch (e) {
          debugPrint('syncPending delete failed: $e');
          break;
        }
      }

      _updatePendingCount();
    }

    // 无论有没有待推送数据，都拉取云端数据刷新本地
    await pullFromCloud();
  }

  // 合并云端数据到本地：有server_id的记录以云端为准
  Future<void> _mergeCloudData(List<Transaction> cloudList) async {
    // 本地已有的 synced 记录，用云端数据覆盖
    final localSynced = await _db.getTransactions();
    final localByServerId = <int, Transaction>{};
    for (final t in localSynced) {
      if (t.serverId != null) localByServerId[t.serverId!] = t;
    }

    for (final cloud in cloudList) {
      if (cloud.serverId == null) continue;
      final local = localByServerId[cloud.serverId];
      if (local != null) {
        // 更新本地记录
        await _db.updateTransaction(cloud.copyWith(id: local.id, syncStatus: SyncStatus.synced));
      } else {
        // 新记录，插入本地
        await _db.insertTransaction(cloud.copyWith(id: null, syncStatus: SyncStatus.synced));
      }
    }
  }

  // ====== 统计 ======

  void computeMonthStats(int year, int month) {
    _computeStats(year, month);
    notifyListeners();
  }

  void _computeStats(int year, int month) {
    final prefix = '$year-${month.toString().padLeft(2, '0')}';

    double incomeSum = 0;
    double expenseSum = 0;
    final expByCat = <int, double>{};
    final incByCat = <int, double>{};
    final dayAgg = <String, Map<String, double>>{};

    for (final t in _transactions) {
      final dateKey = '${t.date.year}-${t.date.month.toString().padLeft(2, '0')}-${t.date.day.toString().padLeft(2, '0')}';

      if (t.type == TransactionType.income) {
        incomeSum += t.amount;
        incByCat[t.categoryId] = (incByCat[t.categoryId] ?? 0) + t.amount;
      } else {
        expenseSum += t.amount;
        expByCat[t.categoryId] = (expByCat[t.categoryId] ?? 0) + t.amount;
      }

      dayAgg.putIfAbsent(dateKey, () => {'income': 0, 'expense': 0});
      if (t.type == TransactionType.income) {
        dayAgg[dateKey]!['income'] = (dayAgg[dateKey]!['income'] ?? 0) + t.amount;
      } else {
        dayAgg[dateKey]!['expense'] = (dayAgg[dateKey]!['expense'] ?? 0) + t.amount;
      }
    }

    _monthlyIncome = incomeSum;
    _monthlyExpense = expenseSum;
    _expenseBreakdown = expByCat;
    _incomeBreakdown = incByCat;
    _dailyStats = dayAgg.entries
        .where((e) => e.key.startsWith(prefix))
        .map((e) => {'date': e.key, 'income': e.value['income'] ?? 0, 'expense': e.value['expense'] ?? 0})
        .toList();
    _dailyStats.sort((a, b) => (a['date'] as String).compareTo(b['date'] as String));
  }

  Future<void> loadMonthStatsForYear(int year) async {
    final allTx = await _db.getTransactions(
      startDate: DateTime(year, 1, 1),
      endDate: DateTime(year, 12, 31),
    );

    final monthAgg = <String, Map<String, double>>{};
    for (final t in allTx) {
      final mKey = '${t.date.year}-${t.date.month.toString().padLeft(2, '0')}';
      monthAgg.putIfAbsent(mKey, () => {'income': 0, 'expense': 0});
      if (t.type == TransactionType.income) {
        monthAgg[mKey]!['income'] = (monthAgg[mKey]!['income'] ?? 0) + t.amount;
      } else {
        monthAgg[mKey]!['expense'] = (monthAgg[mKey]!['expense'] ?? 0) + t.amount;
      }
    }

    _monthlyTrend = monthAgg.entries
        .map((e) => {'month': e.key, 'income': e.value['income'] ?? 0, 'expense': e.value['expense'] ?? 0})
        .toList();
    _monthlyTrend.sort((a, b) => (a['month'] as String).compareTo(b['month'] as String));

    notifyListeners();
  }

  void _updatePendingCount() async {
    final pending = await _db.getPendingTransactions();
    _pendingCount = pending.length;
  }

  // ====== 分类 ======

  Category? getCategoryById(int id) {
    try {
      return _categories.firstWhere((c) => c.id == id);
    } catch (_) {
      return Category.findById(id);
    }
  }

  Future<void> addCustomCategory(Category cat) async {
    await _db.insertCategory(cat);
    _categories.add(cat);
    notifyListeners();
  }

  Future<void> removeCustomCategory(int id) async {
    await _db.deleteCategory(id);
    _categories.removeWhere((c) => c.id == id);
    notifyListeners();
  }

  // ====== 列表分组 ======

  List<Map<String, dynamic>> getGroupedTransactions() {
    final groups = <String, List<Transaction>>{};
    for (final t in _transactions) {
      final key = '${t.date.year}-${t.date.month.toString().padLeft(2, '0')}-${t.date.day.toString().padLeft(2, '0')}';
      groups.putIfAbsent(key, () => []).add(t);
    }
    final result = groups.entries.map((e) {
      final date = DateTime.parse(e.key);
      final dayIncome = e.value
          .where((t) => t.type == TransactionType.income)
          .fold<double>(0, (sum, t) => sum + t.amount);
      final dayExpense = e.value
          .where((t) => t.type == TransactionType.expense)
          .fold<double>(0, (sum, t) => sum + t.amount);
      return {
        'date': date,
        'dateKey': e.key,
        'transactions': e.value,
        'dayIncome': dayIncome,
        'dayExpense': dayExpense,
      };
    }).toList();
    result.sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));
    return result;
  }
}
