import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/transaction_provider.dart';
import '../providers/budget_provider.dart';
import '../widgets/month_selector.dart';
import 'login_page.dart';
import 'category_manage_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late int _year;
  late int _month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _year = now.year;
    _month = now.month;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BudgetProvider>().loadBudgets(_year, _month);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final auth = context.watch<AuthProvider>();
    final budget = context.watch<BudgetProvider>();
    final txProvider = context.watch<TransactionProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text('我的', style: TextStyle(fontWeight: FontWeight.w700, color: cs.onSurface)),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 100),
        children: [
          // User card
          Padding(
            padding: const EdgeInsets.all(16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      width: 56, height: 56,
                      decoration: BoxDecoration(
                        color: cs.primaryContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(Icons.person, size: 28, color: cs.primary),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(auth.user?.username ?? '用户', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: cs.onSurface)),
                          const SizedBox(height: 2),
                          Text('已登录', style: TextStyle(fontSize: 13, color: Colors.green.shade600)),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: cs.onSurface.withValues(alpha: 0.3)),
                  ],
                ),
              ),
            ),
          ),

          // Budget section
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            child: Text('预算管理', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: cs.onSurface)),
          ),
          MonthSelector(
            year: _year, month: _month,
            onPrev: () {
              setState(() {
                if (_month == 1) { _month = 12; _year--; }
                else { _month--; }
              });
              budget.loadBudgets(_year, _month);
            },
            onNext: () {
              setState(() {
                if (_month == 12) { _month = 1; _year++; }
                else { _month++; }
              });
              budget.loadBudgets(_year, _month);
            },
          ),

          // Total budget
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.savings_rounded, size: 20, color: cs.primary),
                        const SizedBox(width: 8),
                        Text('月度总预算', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: cs.onSurface)),
                        const Spacer(),
                        GestureDetector(
                          onTap: () => _editBudget('月度总预算', budget.totalBudget, (v) => budget.setTotalBudget(v)),
                          child: Text(budget.totalBudget > 0 ? '¥${_fmt(budget.totalBudget)}' : '点击设置',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500,
                                  color: budget.totalBudget > 0 ? cs.primary : cs.onSurface.withValues(alpha: 0.4))),
                        ),
                      ],
                    ),
                    if (budget.totalBudget > 0) ...[
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (txProvider.monthlyExpense / budget.totalBudget).clamp(0.0, 1.0),
                          minHeight: 6,
                          backgroundColor: cs.primary.withValues(alpha: 0.12),
                          valueColor: AlwaysStoppedAnimation(
                            txProvider.monthlyExpense > budget.totalBudget ? Colors.red.shade400 : cs.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '已使用 ¥${_fmt(txProvider.monthlyExpense)} / ¥${_fmt(budget.totalBudget)}',
                        style: TextStyle(fontSize: 11, color: cs.onSurface.withValues(alpha: 0.5)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Category budgets
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
            child: Text('分类预算', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: cs.onSurface)),
          ),
          ...txProvider.expenseCategories.map((cat) {
            final catBudget = budget.getCategoryBudget(cat.id);
            final spent = txProvider.expenseBreakdown[cat.id] ?? 0;
            final hasBudget = catBudget != null && catBudget > 0;

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36, height: 36,
                            decoration: BoxDecoration(color: cat.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                            child: Icon(cat.icon, size: 18, color: cat.color),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(cat.name, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: cs.onSurface)),
                          ),
                          GestureDetector(
                            onTap: () => _editBudget(cat.name, catBudget ?? 0, (v) => budget.setCategoryBudget(cat.id, v)),
                            child: Text(
                              hasBudget ? '¥${_fmt(catBudget)}' : '设置',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500,
                                  color: hasBudget ? cs.primary : cs.onSurface.withValues(alpha: 0.4)),
                            ),
                          ),
                          if (hasBudget)
                            GestureDetector(
                              onTap: () => budget.removeCategoryBudget(cat.id),
                              child: Icon(Icons.close_rounded, size: 16, color: cs.onSurface.withValues(alpha: 0.3)),
                            ),
                        ],
                      ),
                      if (hasBudget) ...[
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: (spent / catBudget).clamp(0.0, 1.0),
                            minHeight: 4,
                            backgroundColor: cat.color.withValues(alpha: 0.12),
                            valueColor: AlwaysStoppedAnimation(spent > catBudget ? Colors.red.shade400 : cat.color),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '已用 ¥${_fmt(spent)} / ¥${_fmt(catBudget)}',
                          style: TextStyle(fontSize: 10, color: cs.onSurface.withValues(alpha: 0.45)),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }),

          // Category management
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const CategoryManagePage()));
              },
              icon: Icon(Icons.category_rounded, color: Theme.of(context).colorScheme.primary),
              label: Text('管理分类', style: TextStyle(color: Theme.of(context).colorScheme.primary)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3)),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Logout
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: OutlinedButton.icon(
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('退出登录'),
                    content: const Text('确定要退出登录吗？'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
                      TextButton(onPressed: () => Navigator.pop(ctx, true),
                          child: Text('退出', style: TextStyle(color: Colors.red.shade400))),
                    ],
                  ),
                );
                if (confirm == true && context.mounted) {
                  await context.read<AuthProvider>().logout();
                  if (context.mounted) {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginPage()),
                      (_) => false,
                    );
                  }
                }
              },
              icon: Icon(Icons.logout_rounded, color: Colors.red.shade400),
              label: Text('退出登录', style: TextStyle(color: Colors.red.shade400)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: Colors.red.shade200),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Future<void> _editBudget(String name, double current, Future<void> Function(double) onSave) async {
    final controller = TextEditingController(text: current > 0 ? _fmt(current) : '');
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('设置预算 - $name'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          decoration: InputDecoration(
            prefixText: '¥ ',
            hintText: '输入预算金额',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(
            onPressed: () {
              final v = double.tryParse(controller.text.trim());
              Navigator.pop(ctx, v);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );

    if (result != null && result >= 0 && mounted) {
      await onSave(result);
    }
    controller.dispose();
  }

  String _fmt(double v) {
    if (v == v.roundToDouble()) return v.toStringAsFixed(0);
    return v.toStringAsFixed(2);
  }
}
