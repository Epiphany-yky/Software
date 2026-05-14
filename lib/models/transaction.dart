enum TransactionType { income, expense }
enum SyncStatus { synced, pending_create, pending_update, pending_delete }

class Transaction {
  final int? id;
  final int? serverId;
  final double amount;
  final int categoryId;
  final TransactionType type;
  final DateTime date;
  final String? note;
  final DateTime? createdAt;
  final SyncStatus syncStatus;

  Transaction({
    this.id,
    this.serverId,
    required this.amount,
    required this.categoryId,
    required this.type,
    required this.date,
    this.note,
    this.createdAt,
    this.syncStatus = SyncStatus.synced,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      if (serverId != null) 'server_id': serverId,
      'amount': amount,
      'category_id': categoryId,
      'type': type.index,
      'date': date.toIso8601String().split('T')[0],
      'note': note ?? '',
      'created_at': createdAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
      'sync_status': syncStatus.index,
    };
  }

  factory Transaction.fromMap(Map<String, dynamic> map) {
    return Transaction(
      id: map['id'] as int?,
      serverId: map['server_id'] as int?,
      amount: (map['amount'] as num).toDouble(),
      categoryId: map['category_id'] as int,
      type: TransactionType.values[map['type'] as int],
      date: DateTime.parse(map['date'] as String),
      note: (map['note'] as String?)?.isEmpty ?? true ? null : map['note'] as String?,
      createdAt: map['created_at'] != null ? DateTime.parse(map['created_at'] as String) : null,
      syncStatus: map['sync_status'] != null ? SyncStatus.values[map['sync_status'] as int] : SyncStatus.synced,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': serverId, // 上传时用云端ID
      'amount': amount,
      'category_id': categoryId,
      'type': type.index,
      'date': date.toIso8601String().split('T')[0],
      'note': note ?? '',
    };
  }

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      serverId: json['id'] as int?,
      amount: double.tryParse(json['amount'].toString()) ?? 0,
      categoryId: json['category_id'] as int,
      type: TransactionType.values[json['type'] as int],
      date: DateTime.parse(json['date'] as String),
      note: json['note'] as String?,
      syncStatus: SyncStatus.synced,
    );
  }

  Transaction copyWith({
    int? id,
    int? serverId,
    double? amount,
    int? categoryId,
    TransactionType? type,
    DateTime? date,
    String? note,
    SyncStatus? syncStatus,
  }) {
    return Transaction(
      id: id ?? this.id,
      serverId: serverId ?? this.serverId,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      type: type ?? this.type,
      date: date ?? this.date,
      note: note ?? this.note,
      createdAt: createdAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }
}
