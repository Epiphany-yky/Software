import 'package:sqflite/sqflite.dart' hide Transaction;
import 'package:path/path.dart';
import '../models/transaction.dart';
import '../models/category.dart';

class DatabaseService {
  static Database? _database;
  static const String _dbName = 'ledger.db';
  static const int _dbVersion = 2;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        server_id INTEGER,
        amount REAL NOT NULL,
        category_id INTEGER NOT NULL,
        type INTEGER NOT NULL,
        date TEXT NOT NULL,
        note TEXT DEFAULT '',
        created_at TEXT NOT NULL,
        sync_status INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        icon_code INTEGER NOT NULL,
        color INTEGER NOT NULL,
        type INTEGER NOT NULL,
        is_default INTEGER DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE budgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category_id INTEGER,
        amount REAL NOT NULL,
        month TEXT NOT NULL,
        is_total INTEGER DEFAULT 0
      )
    ''');

    for (final cat in Category.allDefaults) {
      await db.insert('categories', cat.toMap(), conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE transactions ADD COLUMN server_id INTEGER');
      await db.execute('ALTER TABLE transactions ADD COLUMN sync_status INTEGER DEFAULT 0');
      await db.execute('UPDATE transactions SET sync_status = 0 WHERE sync_status IS NULL');
    }
  }

  // ---------- Transactions ----------

  Future<int> insertTransaction(Transaction t) async {
    final db = await database;
    return db.insert('transactions', t.toMap());
  }

  Future<int> updateTransaction(Transaction t) async {
    final db = await database;
    return db.update('transactions', t.toMap(), where: 'id = ?', whereArgs: [t.id]);
  }

  // 软删除：标记为 pending_delete，等云端同步后再真删
  Future<int> softDeleteTransaction(int id) async {
    final db = await database;
    return db.update('transactions',
      {'sync_status': SyncStatus.pending_delete.index},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // 真删除（同步后）
  Future<int> hardDeleteTransaction(int id) async {
    final db = await database;
    return db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Transaction>> getTransactions({
    DateTime? startDate,
    DateTime? endDate,
    TransactionType? type,
    int? categoryId,
    String? keyword,
  }) async {
    final db = await database;
    final conditions = <String>['sync_status != ?'];
    final args = <dynamic>[SyncStatus.pending_delete.index];

    if (startDate != null) {
      conditions.add('date >= ?');
      args.add(startDate.toIso8601String().split('T')[0]);
    }
    if (endDate != null) {
      conditions.add('date <= ?');
      args.add(endDate.toIso8601String().split('T')[0]);
    }
    if (type != null) {
      conditions.add('type = ?');
      args.add(type.index);
    }
    if (categoryId != null) {
      conditions.add('category_id = ?');
      args.add(categoryId);
    }
    if (keyword != null && keyword.isNotEmpty) {
      conditions.add('note LIKE ?');
      args.add('%$keyword%');
    }

    final results = await db.query(
      'transactions',
      where: conditions.join(' AND '),
      whereArgs: args,
      orderBy: 'date DESC, created_at DESC',
    );

    return results.map((m) => Transaction.fromMap(m)).toList();
  }

  // 获取所有待同步记录
  Future<List<Transaction>> getPendingTransactions() async {
    final db = await database;
    final results = await db.query('transactions',
      where: 'sync_status != ?',
      whereArgs: [SyncStatus.synced.index],
    );
    return results.map((m) => Transaction.fromMap(m)).toList();
  }

  // 标记为已同步，回填云端ID
  Future<void> markSynced(int localId, int serverId) async {
    final db = await database;
    await db.update('transactions', {
      'server_id': serverId,
      'sync_status': SyncStatus.synced.index,
    }, where: 'id = ?', whereArgs: [localId]);
  }

  // ---------- Categories ----------

  Future<List<Category>> getCategories() async {
    final db = await database;
    final results = await db.query('categories', orderBy: 'type, id');
    if (results.isEmpty) {
      for (final cat in Category.allDefaults) {
        await db.insert('categories', cat.toMap());
      }
      return Category.allDefaults;
    }
    return results.map((m) => Category.fromMap(m)).toList();
  }

  Future<int> insertCategory(Category c) async {
    final db = await database;
    return db.insert('categories', c.toMap());
  }

  Future<int> deleteCategory(int id) async {
    final db = await database;
    return db.delete('categories', where: 'id = ? AND is_default = 0', whereArgs: [id]);
  }

  // ---------- Budgets ----------

  Future<void> setBudget({int? categoryId, required double amount, required String month}) async {
    final db = await database;
    await db.delete('budgets', where: 'category_id IS ? AND month = ?', whereArgs: [categoryId, month]);
    await db.insert('budgets', {
      'category_id': categoryId,
      'amount': amount,
      'month': month,
      'is_total': categoryId == null ? 1 : 0,
    });
  }

  Future<Map<String, double>> getBudgets(String month) async {
    final db = await database;
    final results = await db.query('budgets', where: 'month = ?', whereArgs: [month]);
    final map = <String, double>{};
    for (final row in results) {
      final catId = row['category_id'];
      final key = catId?.toString() ?? 'total';
      map[key] = (row['amount'] as num).toDouble();
    }
    return map;
  }

  Future<void> clearAll() async {
    final db = await database;
    await db.delete('transactions');
    await db.delete('budgets');
    await db.delete('categories', where: 'is_default = 0');
  }
}
