import 'package:flutter/material.dart';
import 'transaction.dart';

class Category {
  final int id;
  final String name;
  final int iconCodePoint;
  final Color color;
  final TransactionType type;
  final bool isDefault;

  IconData get icon => IconData(iconCodePoint);

  const Category({
    required this.id,
    required this.name,
    required this.iconCodePoint,
    required this.color,
    required this.type,
    this.isDefault = true,
  });

  static const List<Category> defaultIncomeCategories = [
    Category(id: 101, name: '工资', iconCodePoint: 0xe8f9, color: Color(0xFF4CAF50), type: TransactionType.income),       // Icons.work
    Category(id: 102, name: '兼职', iconCodePoint: 0xe172, color: Color(0xFF66BB6A), type: TransactionType.income),      // Icons.business_center
    Category(id: 103, name: '投资', iconCodePoint: 0xe8e5, color: Color(0xFF43A047), type: TransactionType.income),      // Icons.trending_up
    Category(id: 104, name: '礼金', iconCodePoint: 0xe8f6, color: Color(0xFF81C784), type: TransactionType.income),      // Icons.card_giftcard
    Category(id: 105, name: '其他收入', iconCodePoint: 0xe227, color: Color(0xFFA5D6A7), type: TransactionType.income), // Icons.attach_money
  ];

  static const List<Category> defaultExpenseCategories = [
    Category(id: 1, name: '餐饮', iconCodePoint: 0xe532, color: Color(0xFFE91E63), type: TransactionType.expense),       // Icons.restaurant
    Category(id: 2, name: '交通', iconCodePoint: 0xe531, color: Color(0xFFFF5722), type: TransactionType.expense),       // Icons.directions_car
    Category(id: 3, name: '购物', iconCodePoint: 0xe54f, color: Color(0xFF9C27B0), type: TransactionType.expense),       // Icons.shopping_bag
    Category(id: 4, name: '住房', iconCodePoint: 0xe88a, color: Color(0xFF795548), type: TransactionType.expense),        // Icons.home
    Category(id: 5, name: '娱乐', iconCodePoint: 0xee9c, color: Color(0xFF2196F3), type: TransactionType.expense),       // Icons.sports_esports
    Category(id: 6, name: '医疗', iconCodePoint: 0xe53b, color: Color(0xFFF44336), type: TransactionType.expense),       // Icons.local_hospital
    Category(id: 7, name: '教育', iconCodePoint: 0xe55c, color: Color(0xFFFF9800), type: TransactionType.expense),       // Icons.school
    Category(id: 8, name: '通讯', iconCodePoint: 0xe325, color: Color(0xFF00BCD4), type: TransactionType.expense),        // Icons.phone_android
    Category(id: 9, name: '服饰', iconCodePoint: 0xe84d, color: Color(0xFF673AB7), type: TransactionType.expense),       // Icons.checkroom
    Category(id: 10, name: '其他支出', iconCodePoint: 0xe5d3, color: Color(0xFF607D8B), type: TransactionType.expense),  // Icons.more_horiz
  ];

  static List<Category> get allDefaults => [...defaultExpenseCategories, ...defaultIncomeCategories];

  static Category? findById(int id) {
    for (final cat in allDefaults) {
      if (cat.id == id) return cat;
    }
    return null;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'icon_code': iconCodePoint,
      'color': color.toARGB32(),
      'type': type.index,
      'is_default': isDefault ? 1 : 0,
    };
  }

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'] as int,
      name: map['name'] as String,
      iconCodePoint: map['icon_code'] as int,
      color: Color(map['color'] as int),
      type: TransactionType.values[map['type'] as int],
      isDefault: (map['is_default'] as int) == 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'icon_code': iconCodePoint,
      'color': color.toARGB32(),
      'type': type.index,
    };
  }

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id'] as int,
      name: json['name'] as String,
      iconCodePoint: json['icon_code'] as int,
      color: Color(json['color'] as int),
      type: TransactionType.values[json['type'] as int],
    );
  }
}
