import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/transaction_provider.dart';
import '../models/transaction.dart';
import '../widgets/month_selector.dart';

class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key});

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage> {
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
    final tx = context.read<TransactionProvider>();
    tx.computeMonthStats(_year, _month);
    await tx.loadMonthStatsForYear(_year);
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
    final txProvider = context.watch<TransactionProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text('统计', style: TextStyle(fontWeight: FontWeight.w700, color: cs.onSurface)),
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 100),
          children: [
            MonthSelector(year: _year, month: _month, onPrev: _prevMonth, onNext: _nextMonth),

            // Income vs Expense bar
            _buildSummaryBar(cs, txProvider),
            const SizedBox(height: 8),

            // Expense category pie
            _buildExpensePieChart(cs, txProvider),
            const SizedBox(height: 8),

            // Income category pie
            _buildIncomePieChart(cs, txProvider),
            const SizedBox(height: 8),

            // Daily trend
            if (txProvider.dailyStats.isNotEmpty)
              _buildDailyTrend(cs, txProvider),
            const SizedBox(height: 8),

            // Monthly trend
            if (txProvider.monthlyTrend.length > 1)
              _buildMonthlyTrend(cs, txProvider),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryBar(ColorScheme cs, TransactionProvider tx) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text('本月收支概览', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: cs.onSurface)),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        Icon(Icons.arrow_downward_rounded, color: Colors.red.shade400, size: 20),
                        const SizedBox(height: 4),
                        Text('支出', style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.5))),
                        const SizedBox(height: 4),
                        Text('¥${_fmt(tx.monthlyExpense)}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: cs.onSurface)),
                      ],
                    ),
                  ),
                  Container(width: 1, height: 48, color: cs.outlineVariant),
                  Expanded(
                    child: Column(
                      children: [
                        Icon(Icons.arrow_upward_rounded, color: Colors.green, size: 20),
                        const SizedBox(height: 4),
                        Text('收入', style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.5))),
                        const SizedBox(height: 4),
                        Text('¥${_fmt(tx.monthlyIncome)}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: cs.onSurface)),
                      ],
                    ),
                  ),
                  Container(width: 1, height: 48, color: cs.outlineVariant),
                  Expanded(
                    child: Column(
                      children: [
                        Icon(Icons.account_balance_wallet_rounded, color: tx.monthlyBalance >= 0 ? Colors.green : Colors.red.shade400, size: 20),
                        const SizedBox(height: 4),
                        Text('结余', style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.5))),
                        const SizedBox(height: 4),
                        Text('¥${_fmt(tx.monthlyBalance)}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700,
                            color: tx.monthlyBalance >= 0 ? Colors.green : Colors.red.shade400)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpensePieChart(ColorScheme cs, TransactionProvider tx) {
    final breakdown = tx.expenseBreakdown;
    if (breakdown.isEmpty || tx.monthlyExpense == 0) {
      return _buildEmptyChart(cs, '支出分类分布', '暂无支出数据');
    }

    return _buildPieCard(cs, '支出分类分布', breakdown, tx, TransactionType.expense, tx.monthlyExpense);
  }

  Widget _buildIncomePieChart(ColorScheme cs, TransactionProvider tx) {
    final breakdown = tx.incomeBreakdown;
    if (breakdown.isEmpty || tx.monthlyIncome == 0) {
      return _buildEmptyChart(cs, '收入分类分布', '暂无收入数据');
    }

    return _buildPieCard(cs, '收入分类分布', breakdown, tx, TransactionType.income, tx.monthlyIncome);
  }

  Widget _buildPieCard(ColorScheme cs, String title, Map<int, double> breakdown, TransactionProvider tx, TransactionType type, double total) {
    final entries = breakdown.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final sections = <PieChartSectionData>[];
    final legends = <_LegendItem>[];

    for (final e in entries) {
      final cat = tx.getCategoryById(e.key);
      final pct = total > 0 ? e.value / total * 100 : 0.0;
      sections.add(PieChartSectionData(
        value: e.value,
        color: cat?.color ?? Colors.grey,
        radius: 45,
        titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.white),
        title: pct > 10 ? '${pct.round()}%' : '',
      ));
      legends.add(_LegendItem(color: cat?.color ?? Colors.grey, name: cat?.name ?? '未知', value: e.value, pct: pct));
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: cs.onSurface)),
            const SizedBox(height: 12),
            Row(
              children: [
                SizedBox(
                  width: 120,
                  height: 120,
                  child: PieChart(PieChartData(sections: sections, centerSpaceRadius: 25, sectionsSpace: 2)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    children: legends.map((l) => Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Row(
                        children: [
                          Container(width: 8, height: 8, decoration: BoxDecoration(color: l.color, borderRadius: BorderRadius.circular(2))),
                          const SizedBox(width: 6),
                          Expanded(child: Text(l.name, style: TextStyle(fontSize: 11, color: cs.onSurface), overflow: TextOverflow.ellipsis)),
                          Text('¥${_fmt(l.value)}', style: TextStyle(fontSize: 11, color: cs.onSurface.withValues(alpha: 0.6))),
                        ],
                      ),
                    )).toList(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyChart(ColorScheme cs, String title, String hint) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: cs.onSurface)),
            const SizedBox(height: 16),
            Icon(Icons.pie_chart_outline, size: 48, color: cs.onSurface.withValues(alpha: 0.2)),
            const SizedBox(height: 8),
            Text(hint, style: TextStyle(fontSize: 13, color: cs.onSurface.withValues(alpha: 0.4))),
          ],
        ),
      ),
    );
  }

  Widget _buildDailyTrend(ColorScheme cs, TransactionProvider tx) {
    final maxY = tx.dailyStats
        .map((d) => ((d['expense'] as num?)?.toDouble() ?? 0) + ((d['income'] as num?)?.toDouble() ?? 0))
        .reduce((a, b) => a > b ? a : b);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('每日收支', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: cs.onSurface)),
            const SizedBox(height: 20),
            SizedBox(
              height: 180,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: maxY * 1.3,
                  barGroups: tx.dailyStats.asMap().entries.map((e) {
                    final d = e.value;
                    final day = int.tryParse((d['date'] as String).split('-').last) ?? 0;
                    return BarChartGroupData(
                      x: day,
                      barRods: [
                        BarChartRodData(
                          toY: (d['expense'] as num?)?.toDouble() ?? 0,
                          color: Colors.red.shade300,
                          width: 8,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                        ),
                        BarChartRodData(
                          toY: (d['income'] as num?)?.toDouble() ?? 0,
                          color: Colors.green.shade300,
                          width: 8,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                        ),
                      ],
                    );
                  }).toList(),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() % 5 == 1 || value.toInt() % 5 == 0) {
                            return Text('${value.toInt()}', style: TextStyle(fontSize: 10, color: cs.onSurface.withValues(alpha: 0.5)));
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                    ),
                  ),
                  gridData: FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _legendDot(Colors.red.shade300, '支出'),
                const SizedBox(width: 20),
                _legendDot(Colors.green.shade300, '收入'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthlyTrend(ColorScheme cs, TransactionProvider tx) {
    final maxY = tx.monthlyTrend
        .map((d) => ((d['expense'] as num?)?.toDouble() ?? 0) + ((d['income'] as num?)?.toDouble() ?? 0))
        .reduce((a, b) => a > b ? a : b);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('年度趋势', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: cs.onSurface)),
            const SizedBox(height: 20),
            SizedBox(
              height: 180,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: maxY * 1.3,
                  barGroups: tx.monthlyTrend.asMap().entries.map((e) {
                    final d = e.value;
                    final month = int.tryParse((d['month'] as String).split('-').last) ?? 0;
                    return BarChartGroupData(
                      x: month,
                      barRods: [
                        BarChartRodData(
                          toY: (d['expense'] as num?)?.toDouble() ?? 0,
                          color: Colors.red.shade300,
                          width: 10,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                        ),
                        BarChartRodData(
                          toY: (d['income'] as num?)?.toDouble() ?? 0,
                          color: Colors.green.shade300,
                          width: 10,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                        ),
                      ],
                    );
                  }).toList(),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          return Text('${value.toInt()}月', style: TextStyle(fontSize: 10, color: cs.onSurface.withValues(alpha: 0.5)));
                        },
                      ),
                    ),
                  ),
                  gridData: FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _legendDot(Colors.red.shade300, '支出'),
                const SizedBox(width: 20),
                _legendDot(Colors.green.shade300, '收入'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
      ],
    );
  }

  String _fmt(double v) {
    if (v == v.roundToDouble()) return v.toStringAsFixed(0);
    return v.toStringAsFixed(2);
  }
}

class _LegendItem {
  final Color color;
  final String name;
  final double value;
  final double pct;
  const _LegendItem({required this.color, required this.name, required this.value, required this.pct});
}
