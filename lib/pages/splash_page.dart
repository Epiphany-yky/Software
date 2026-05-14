import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/transaction_provider.dart';
import '../providers/budget_provider.dart';
import 'login_page.dart';
import 'main_shell.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final auth = context.read<AuthProvider>();
    await auth.tryAutoLogin();
    final txProvider = context.read<TransactionProvider>();
    await txProvider.init();

    if (!mounted) return;

    if (auth.isLoggedIn) {
      final budget = context.read<BudgetProvider>();
      budget.setUserId(auth.user!.userId);
      txProvider.setUserId(auth.user!.userId);

      final now = DateTime.now();
      await txProvider.loadTransactions(
        startDate: DateTime(now.year, now.month, 1),
        endDate: DateTime(now.year, now.month + 1, 0),
      );
      txProvider.computeMonthStats(now.year, now.month);
      await budget.loadBudgets(now.year, now.month);
      await txProvider.syncPending(); // 推送本地离线数据 + 拉取云端数据

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainShell()),
      );
    } else {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: cs.surface,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(Icons.account_balance_wallet_rounded,
                  size: 36, color: cs.primary),
            ),
            const SizedBox(height: 24),
            Text('记账', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: cs.onSurface)),
            const SizedBox(height: 32),
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: cs.primary),
            ),
          ],
        ),
      ),
    );
  }
}
