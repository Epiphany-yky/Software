import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/transaction_provider.dart';
import '../models/transaction.dart';
import '../widgets/transaction_card.dart';
import '../widgets/month_selector.dart';
import 'add_transaction_page.dart';

class TransactionListPage extends StatefulWidget {
  const TransactionListPage({super.key});

  @override
  State<TransactionListPage> createState() => _TransactionListPageState();
}

class _TransactionListPageState extends State<TransactionListPage> {
  late int _year;
  late int _month;
  String _keyword = '';
  final _searchController = TextEditingController();
  bool _showSearch = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _year = now.year;
    _month = now.month;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    await context.read<TransactionProvider>().loadTransactions(
      startDate: DateTime(_year, _month, 1),
      endDate: DateTime(_year, _month + 1, 0),
      keyword: _keyword.isEmpty ? null : _keyword,
    );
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

  void _toggleSearch() {
    setState(() {
      _showSearch = !_showSearch;
      if (!_showSearch) {
        _keyword = '';
        _searchController.clear();
        _loadData();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final txProvider = context.watch<TransactionProvider>();
    final groups = txProvider.getGroupedTransactions();

    return Scaffold(
      appBar: AppBar(
        title: _showSearch
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: TextStyle(fontSize: 15, color: cs.onSurface),
                decoration: InputDecoration(
                  hintText: '搜索备注...',
                  hintStyle: TextStyle(color: cs.onSurface.withValues(alpha: 0.4), fontSize: 14),
                  border: InputBorder.none,
                  filled: true,
                  fillColor: cs.surfaceContainerHighest.withValues(alpha: 0.4),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  constraints: const BoxConstraints(maxHeight: 40),
                ),
                onChanged: (v) {
                  _keyword = v;
                  _loadData();
                },
              )
            : Text('账单', style: TextStyle(fontWeight: FontWeight.w700, color: cs.onSurface)),
        actions: [
          IconButton(
            icon: Icon(_showSearch ? Icons.close_rounded : Icons.search_rounded, color: cs.onSurface),
            onPressed: _toggleSearch,
          ),
        ],
      ),
      body: Column(
        children: [
          if (!_showSearch)
            MonthSelector(year: _year, month: _month, onPrev: _prevMonth, onNext: _nextMonth),
          Expanded(
            child: groups.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.receipt_long, size: 56, color: cs.onSurface.withValues(alpha: 0.2)),
                        const SizedBox(height: 12),
                        Text('暂无账单记录', style: TextStyle(color: cs.onSurface.withValues(alpha: 0.4), fontSize: 14)),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadData,
                    child: ListView.builder(
                      padding: const EdgeInsets.only(bottom: 100),
                      itemCount: groups.length,
                      itemBuilder: (context, index) {
                        final group = groups[index];
                        final date = group['date'] as DateTime;
                        final transactions = group['transactions'] as List<Transaction>;
                        final dayIncome = group['dayIncome'] as double;
                        final dayExpense = group['dayExpense'] as double;

                        final now = DateTime.now();
                        final isToday = date.year == now.year && date.month == now.month && date.day == now.day;
                        final weekDays = ['一', '二', '三', '四', '五', '六', '日'];
                        final weekday = weekDays[date.weekday - 1];

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Day header
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 16, 16, 4),
                              child: Row(
                                children: [
                                  Text(
                                    '${date.month}月${date.day}日',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: cs.onSurface),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: isToday ? cs.primary : cs.surfaceContainerHighest,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      isToday ? '今天' : '周$weekday',
                                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600,
                                          color: isToday ? cs.onPrimary : cs.onSurface.withValues(alpha: 0.5)),
                                    ),
                                  ),
                                  const Spacer(),
                                  if (dayIncome > 0)
                                    Text('收 ¥${_fmt(dayIncome)}',
                                        style: TextStyle(fontSize: 12, color: Colors.green.shade600, fontWeight: FontWeight.w500)),
                                  if (dayIncome > 0 && dayExpense > 0) const SizedBox(width: 8),
                                  if (dayExpense > 0)
                                    Text('支 ¥${_fmt(dayExpense)}',
                                        style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6), fontWeight: FontWeight.w500)),
                                ],
                              ),
                            ),
                            // Day transactions
                            ...transactions.map((t) => TransactionCard(
                                  transaction: t,
                                  category: txProvider.getCategoryById(t.categoryId),
                                  onTap: () => _editTransaction(t),
                                )),
                          ],
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddTransactionPage()));
          if (result == true && mounted) _loadData();
        },
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  Future<void> _editTransaction(Transaction t) async {
    final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => AddTransactionPage(transaction: t)));
    if (result == true && mounted) _loadData();
  }

  String _fmt(double v) {
    if (v == v.roundToDouble()) return v.toStringAsFixed(0);
    return v.toStringAsFixed(2);
  }
}
