import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/transaction_provider.dart';
import '../models/category.dart';
import '../models/transaction.dart';

class CategoryManagePage extends StatefulWidget {
  const CategoryManagePage({super.key});

  @override
  State<CategoryManagePage> createState() => _CategoryManagePageState();
}

class _CategoryManagePageState extends State<CategoryManagePage> {
  static const _presetIcons = [
    Icons.home, Icons.work, Icons.school, Icons.restaurant,
    Icons.shopping_cart, Icons.flight, Icons.local_hospital,
    Icons.fitness_center, Icons.pets, Icons.child_care,
    Icons.movie, Icons.headphones, Icons.sports_soccer,
    Icons.book, Icons.computer, Icons.phone_iphone,
    Icons.directions_car, Icons.local_gas_station,
    Icons.water_drop, Icons.bolt, Icons.card_giftcard,
    Icons.coffee, Icons.wine_bar, Icons.celebration,
    Icons.favorite, Icons.star, Icons.thumb_up,
    Icons.build, Icons.brush, Icons.camera_alt,
  ];

  static const _presetColors = [
    Colors.red, Colors.pink, Colors.purple, Colors.deepPurple,
    Colors.indigo, Colors.blue, Colors.lightBlue, Colors.cyan,
    Colors.teal, Colors.green, Colors.lightGreen, Colors.lime,
    Colors.amber, Colors.orange, Colors.deepOrange, Colors.brown,
    Colors.blueGrey,
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final provider = context.watch<TransactionProvider>();
    final customCategories = provider.categories
        .where((c) => !c.isDefault)
        .toList();
    final defaultCategories = provider.categories
        .where((c) => c.isDefault)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('管理分类', style: TextStyle(fontWeight: FontWeight.w600)),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _showAddDialog(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          if (customCategories.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text('自定义分类', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: cs.primary)),
            ),
            ...customCategories.map((cat) => _buildCategoryTile(cat, cs, canDelete: true)),
          ],
          Padding(
            padding: EdgeInsets.fromLTRB(20, customCategories.isNotEmpty ? 20 : 16, 20, 8),
            child: Text('预设分类', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: cs.onSurface.withValues(alpha: 0.5))),
          ),
          ...defaultCategories.where((c) => c.type == TransactionType.expense).map((cat) => _buildCategoryTile(cat, cs)),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: Text('预设收入分类', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: cs.onSurface.withValues(alpha: 0.5))),
          ),
          ...defaultCategories.where((c) => c.type == TransactionType.income).map((cat) => _buildCategoryTile(cat, cs)),
        ],
      ),
    );
  }

  Widget _buildCategoryTile(Category cat, ColorScheme cs, {bool canDelete = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      child: Card(
        child: ListTile(
          leading: Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: cat.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(cat.icon, size: 20, color: cat.color),
          ),
          title: Text(cat.name, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: cs.onSurface)),
          trailing: canDelete
              ? IconButton(
                  icon: Icon(Icons.delete_outline_rounded, size: 20, color: Colors.red.shade300),
                  onPressed: () => _confirmDelete(cat),
                )
              : null,
        ),
      ),
    );
  }

  void _confirmDelete(Category cat) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除分类'),
        content: Text('确定要删除"${cat.name}"分类吗？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('删除', style: TextStyle(color: Colors.red.shade400)),
          ),
        ],
      ),
    );
    if (confirm == true && context.mounted) {
      context.read<TransactionProvider>().removeCustomCategory(cat.id);
    }
  }

  Future<void> _showAddDialog() async {
    final nameController = TextEditingController();
    TransactionType type = TransactionType.expense;
    int selectedIconIndex = 0;
    Color selectedColor = _presetColors[0];

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('添加自定义分类'),
              insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameController,
                      autofocus: true,
                      decoration: InputDecoration(
                        labelText: '分类名称',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text('类型', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.grey.shade700)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setDialogState(() => type = TransactionType.expense),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: type == TransactionType.expense ? Colors.red.shade50 : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: type == TransactionType.expense ? Colors.red.shade300 : Colors.transparent),
                              ),
                              child: const Center(child: Text('支出', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setDialogState(() => type = TransactionType.income),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: type == TransactionType.income ? Colors.green.shade50 : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: type == TransactionType.income ? Colors.green.shade300 : Colors.transparent),
                              ),
                              child: const Center(child: Text('收入', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text('图标', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.grey.shade700)),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 44,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _presetIcons.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 6),
                        itemBuilder: (_, i) => GestureDetector(
                          onTap: () => setDialogState(() => selectedIconIndex = i),
                          child: Container(
                            width: 44, height: 44,
                            decoration: BoxDecoration(
                              color: selectedIconIndex == i ? selectedColor.withValues(alpha: 0.12) : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: selectedIconIndex == i ? selectedColor : Colors.transparent, width: 2),
                            ),
                            child: Icon(_presetIcons[i], size: 22, color: selectedIconIndex == i ? selectedColor : Colors.grey.shade500),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text('颜色', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.grey.shade700)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _presetColors.map((c) {
                        final selected = selectedColor == c;
                        return GestureDetector(
                          onTap: () => setDialogState(() => selectedColor = c),
                          child: Container(
                            width: 32, height: 32,
                            decoration: BoxDecoration(
                              color: c,
                              shape: BoxShape.circle,
                              border: selected ? Border.all(color: Colors.white, width: 3) : null,
                              boxShadow: selected ? [BoxShadow(color: c.withValues(alpha: 0.5), blurRadius: 6)] : null,
                            ),
                            child: selected ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
                TextButton(
                  onPressed: () {
                    if (nameController.text.trim().isEmpty) return;
                    Navigator.pop(ctx, true);
                  },
                  child: const Text('添加'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true && context.mounted) {
      final provider = context.read<TransactionProvider>();
      final newId = DateTime.now().millisecondsSinceEpoch;
      final cat = Category(
        id: newId,
        name: nameController.text.trim(),
        iconCodePoint: _presetIcons[selectedIconIndex].codePoint,
        color: selectedColor,
        type: type,
        isDefault: false,
      );
      provider.addCustomCategory(cat);
    }
    nameController.dispose();
  }
}
