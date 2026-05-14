import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/transaction.dart';
import '../providers/transaction_provider.dart';
import '../widgets/category_picker.dart';

class AddTransactionPage extends StatefulWidget {
  final Transaction? transaction;
  const AddTransactionPage({super.key, this.transaction});

  @override
  State<AddTransactionPage> createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends State<AddTransactionPage> {
  late TransactionType _type;
  late int _categoryId;
  late DateTime _date;
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  bool _saving = false;

  bool get _isEditing => widget.transaction != null;

  @override
  void initState() {
    super.initState();
    final tx = widget.transaction;
    _type = tx?.type ?? TransactionType.expense;
    _date = tx?.date ?? DateTime.now();

    final provider = context.read<TransactionProvider>();
    final cats = _type == TransactionType.expense
        ? provider.expenseCategories
        : provider.incomeCategories;

    if (tx != null) {
      _categoryId = tx.categoryId;
      _amountController.text = tx.amount.toString();
      _noteController.text = tx.note ?? '';
    } else if (cats.isNotEmpty) {
      _categoryId = cats.first.id;
    } else {
      _categoryId = 1;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final amountText = _amountController.text.trim();
    if (amountText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入金额'), duration: Duration(seconds: 2)),
      );
      return;
    }
    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入有效金额'), duration: Duration(seconds: 2)),
      );
      return;
    }

    setState(() => _saving = true);

    final provider = context.read<TransactionProvider>();
    final tx = Transaction(
      id: widget.transaction?.id,
      serverId: widget.transaction?.serverId,
      amount: amount,
      categoryId: _categoryId,
      type: _type,
      date: _date,
      note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
      createdAt: widget.transaction?.createdAt,
    );

    if (_isEditing) {
      await provider.updateTransaction(tx);
    } else {
      await provider.addTransaction(tx);
    }

    if (mounted) {
      setState(() => _saving = false);
      Navigator.pop(context, true);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      helpText: '选择日期',
      cancelText: '取消',
      confirmText: '确定',
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final provider = context.watch<TransactionProvider>();
    final categories = _type == TransactionType.expense
        ? provider.expenseCategories
        : provider.incomeCategories;

    if (!categories.any((c) => c.id == _categoryId) && categories.isNotEmpty) {
      _categoryId = categories.first.id;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? '编辑账单' : '记一笔', style: TextStyle(fontWeight: FontWeight.w600)),
        actions: [
          if (_isEditing)
            TextButton(
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('确认删除'),
                    content: const Text('确定要删除这笔记录吗？'),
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
                  await context.read<TransactionProvider>().deleteTransaction(widget.transaction!.id!);
                  if (context.mounted) Navigator.pop(context, true);
                }
              },
              child: Text('删除', style: TextStyle(color: Colors.red.shade400)),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Type toggle
            Container(
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.all(4),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _type = TransactionType.expense),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _type == TransactionType.expense ? Colors.white : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: _type == TransactionType.expense
                              ? [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 4, offset: const Offset(0, 2))]
                              : null,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.arrow_downward_rounded, size: 16, color: _type == TransactionType.expense ? Colors.red.shade400 : cs.onSurface.withValues(alpha: 0.5)),
                            const SizedBox(width: 4),
                            Text('支出', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                                color: _type == TransactionType.expense ? Colors.red.shade400 : cs.onSurface.withValues(alpha: 0.5))),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _type = TransactionType.income),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _type == TransactionType.income ? Colors.white : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: _type == TransactionType.income
                              ? [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 4, offset: const Offset(0, 2))]
                              : null,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.arrow_upward_rounded, size: 16, color: _type == TransactionType.income ? Colors.green : cs.onSurface.withValues(alpha: 0.5)),
                            const SizedBox(width: 4),
                            Text('收入', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                                color: _type == TransactionType.income ? Colors.green : cs.onSurface.withValues(alpha: 0.5))),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Amount input
            Center(
              child: Column(
                children: [
                  Text('金额', style: TextStyle(fontSize: 13, color: cs.onSurface.withValues(alpha: 0.5))),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text('¥', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w300, color: cs.onSurface)),
                      const SizedBox(width: 4),
                      SizedBox(
                        width: 200,
                        child: TextField(
                          controller: _amountController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          textAlign: TextAlign.center,
                          autofocus: !_isEditing,
                          style: TextStyle(fontSize: 40, fontWeight: FontWeight.w700, color: cs.onSurface, letterSpacing: -1),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            hintText: '0.00',
                            hintStyle: TextStyle(color: Colors.grey),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Category picker
            Text('选择分类', style: TextStyle(fontSize: 13, color: cs.onSurface.withValues(alpha: 0.5))),
            const SizedBox(height: 10),
            CategoryPicker(
              categories: categories,
              selectedId: _categoryId,
              onSelected: (id) => setState(() => _categoryId = id),
            ),
            const SizedBox(height: 24),

            // Date & Note
            Row(
              children: [
                Icon(Icons.calendar_today_rounded, size: 18, color: cs.onSurface.withValues(alpha: 0.5)),
                const SizedBox(width: 8),
                Text('日期', style: TextStyle(fontSize: 14, color: cs.onSurface.withValues(alpha: 0.5))),
                const Spacer(),
                GestureDetector(
                  onTap: _pickDate,
                  child: Text(
                    '${_date.year}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: cs.primary),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, size: 18, color: cs.onSurface.withValues(alpha: 0.3)),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _noteController,
              decoration: InputDecoration(
                hintText: '添加备注...',
                hintStyle: TextStyle(color: cs.onSurface.withValues(alpha: 0.35), fontSize: 14),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                prefixIcon: Icon(Icons.edit_note_rounded, color: cs.onSurface.withValues(alpha: 0.4)),
              ),
            ),
            const SizedBox(height: 32),

            // Save button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: cs.primary,
                  foregroundColor: cs.onPrimary,
                ),
                child: _saving
                    ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: cs.onPrimary))
                    : Text(_isEditing ? '保存修改' : '记一笔', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
