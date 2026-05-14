import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/auth_provider.dart';
import '../providers/transaction_provider.dart';
import '../providers/budget_provider.dart';
import '../models/transaction.dart';
import '../widgets/transaction_card.dart';
import '../widgets/month_selector.dart';
import 'add_transaction_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late int _year;
  late int _month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _year = now.year;
    _month = now.month;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    final txProvider = context.read<TransactionProvider>();
    final budget = context.read<BudgetProvider>();
    await txProvider.loadTransactions(
      startDate: DateTime(_year, _month, 1),
      endDate: DateTime(_year, _month + 1, 0),
    );
    txProvider.computeMonthStats(_year, _month);
    await budget.loadBudgets(_year, _month);
    txProvider.syncPending(); // 下拉刷新时尝试同步
  }

  void _prevMonth() {
    setState(() {
      if (_month == 1) { _month = 12; _year--; }
      else { _month--; }
    });
    _loadData();
  }

  void _nextMonth() {
    setState(() {
      if (_month == 12) { _month = 1; _year++; }
      else { _month++; }
    });
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final auth = context.watch<AuthProvider>();
    final txProvider = context.watch<TransactionProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text('记账', style: TextStyle(fontWeight: FontWeight.w700, color: cs.onSurface)),
        actions: [
          IconButton(
            icon: Icon(Icons.add_circle_rounded, color: cs.primary, size: 28),
            onPressed: () => _openAddTransaction(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 100),
          children: [
            _buildGreeting(cs, auth),
            MonthSelector(year: _year, month: _month, onPrev: _prevMonth, onNext: _nextMonth),
            _buildSummaryCards(cs, txProvider),
            const SizedBox(height: 8),
            _buildExpensePie(cs, txProvider),
            const SizedBox(height: 16),
            _buildRecentTransactions(cs, txProvider),
          ],
        ),
      ),
    );
  }

  Widget _buildGreeting(ColorScheme cs, AuthProvider auth) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? '早上好' : hour < 18 ? '下午好' : '晚上好';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Text(
        '👋 $greeting，${auth.user?.username ?? ""}',
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: cs.onSurface),
      ),
    );
  }

  Widget _buildSummaryCards(ColorScheme cs, TransactionProvider tx) {
    final budget = context.watch<BudgetProvider>();
    final budgetUsed = budget.totalBudget > 0
        ? (tx.monthlyExpense / budget.totalBudget).clamp(0.0, 1.0)
        : 0.0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: _SummaryCard(
              label: '本月收入',
              amount: tx.monthlyIncome,
              color: Colors.green,
              icon: Icons.arrow_upward_rounded,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _SummaryCard(
              label: '本月支出',
              amount: tx.monthlyExpense,
              color: Colors.red.shade400,
              icon: Icons.arrow_downward_rounded,
              progress: budget.totalBudget > 0 ? budgetUsed : null,
              progressLabel: budget.totalBudget > 0
                  ? '预算 ¥${_fmt(budget.totalBudget)}'
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpensePie(ColorScheme cs, TransactionProvider tx) {
    final breakdown = tx.expenseBreakdown;
    if (breakdown.isEmpty) {
      return const SizedBox.shrink();
    }

    final total = tx.monthlyExpense;
    final entries = breakdown.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topEntries = entries.take(6).toList();
    final otherSum = entries.skip(6).fold<double>(0, (s, e) => s + e.value);

    final sections = <PieChartSectionData>[];
    final legendColors = <Color>[];
    final legendLabels = <String>[];
    final legendPcts = <double>[];

    for (final e in topEntries) {
      final cat = tx.getCategoryById(e.key);
      final color = cat?.color ?? Colors.grey;
      final pct = total > 0 ? e.value / total * 100 : 0.0;
      sections.add(PieChartSectionData(
        value: e.value,
        color: color,
        radius: 50,
        titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.white),
        title: pct > 8 ? '${pct.round()}%' : '',
      ));
      legendColors.add(color);
      legendLabels.add(cat?.name ?? '未知');
      legendPcts.add(pct);
    }
    if (otherSum > 0) {
      sections.add(PieChartSectionData(
        value: otherSum,
        color: Colors.grey.shade400,
        radius: 50,
        titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.white),
      ));
      legendColors.add(Colors.grey.shade400);
      legendLabels.add('其他');
      legendPcts.add(total > 0 ? otherSum / total * 100 : 0);
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('支出分类', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: cs.onSurface)),
            const SizedBox(height: 12),
            Row(
              children: [
                SizedBox(
                  width: 130,
                  height: 130,
                  child: PieChart(
                    PieChartData(
                      sections: sections,
                      centerSpaceRadius: 30,
                      sectionsSpace: 2,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    children: List.generate(legendColors.length, (i) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Container(
                              width: 10, height: 10,
                              decoration: BoxDecoration(
                                  color: legendColors[i],
                                  borderRadius: BorderRadius.circular(3)),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(legendLabels[i],
                                  style: TextStyle(fontSize: 12, color: cs.onSurface),
                                  overflow: TextOverflow.ellipsis),
                            ),
                            Text('${legendPcts[i].toStringAsFixed(1)}%',
                                style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6))),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentTransactions(ColorScheme cs, TransactionProvider tx) {
    final transactions = tx.transactions.take(8).toList();
    if (transactions.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.receipt_long, size: 48, color: cs.onSurface.withValues(alpha: 0.25)),
              const SizedBox(height: 8),
              Text('暂无账单', style: TextStyle(color: cs.onSurface.withValues(alpha: 0.4), fontSize: 14)),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
          child: Text('近期账单', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: cs.onSurface)),
        ),
        ...transactions.map((t) => TransactionCard(
              transaction: t,
              category: tx.getCategoryById(t.categoryId),
              onTap: () => _openEditTransaction(t),
            )),
      ],
    );
  }

  Future<void> _openAddTransaction() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddTransactionPage()),
    );
    if (result == true && mounted) _loadData();
  }

  Future<void> _openEditTransaction(Transaction t) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddTransactionPage(transaction: t)),
    );
    if (result == true && mounted) _loadData();
  }

  String _fmt(double v) {
    if (v == v.roundToDouble()) return v.toStringAsFixed(0);
    return v.toStringAsFixed(2);
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;
  final IconData icon;
  final double? progress;
  final String? progressLabel;

  const _SummaryCard({
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
    this.progress,
    this.progressLabel,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 28, height: 28,
                  decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8)),
                  child: Icon(icon, size: 16, color: color),
                ),
                const Spacer(),
                Text(label,
                    style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6))),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '¥${_fmt(amount)}',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: cs.onSurface),
            ),
            if (progress != null) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 4,
                  backgroundColor: color.withValues(alpha: 0.15),
                  valueColor: AlwaysStoppedAnimation(progress! > 0.9 ? Colors.red.shade400 : color),
                ),
              ),
              const SizedBox(height: 4),
              Text(progressLabel!,
                  style: TextStyle(fontSize: 10, color: cs.onSurface.withValues(alpha: 0.5))),
            ],
          ],
        ),
      ),
    );
  }

  String _fmt(double v) {
    if (v == v.roundToDouble()) return v.toStringAsFixed(0);
    return v.toStringAsFixed(2);
  }
}
