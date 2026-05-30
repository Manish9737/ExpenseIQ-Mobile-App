import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/shimmer_loader.dart';
import '../../core/widgets/animated_button.dart';
import '../../core/providers/finance_provider.dart';
import '../../core/models/financial_models.dart';
import '../transactions/widgets/add_transaction_sheet.dart';
import 'widgets/notification_bell_sheet.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _isBalanceVisible = true;

  @override
  Widget build(BuildContext context) {
    // Watches data refresh triggers to automatically reload DB queries
    ref.watch(dataRefreshProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = MediaQuery.of(context).size;
    final currency = ref.watch(currencyProvider);
    final userProfileStream = ref.watch(authStateProvider);
    final notificationsAsync = ref.watch(notificationsProvider);
    final unreadCount = notificationsAsync.valueOrNull?.where((n) => !n.isRead).length ?? 0;

    return Scaffold(
      body: userProfileStream.when(
        data: (user) {
          if (user == null) return const Center(child: Text("Unauthorized session"));
          
          return FutureBuilder<Map<String, dynamic>>(
            future: _calculateMetrics(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const DashboardSkeleton();
              }
              
              final metrics = snapshot.data ?? {
                'balance': 0.0,
                'income': 0.0,
                'expense': 0.0,
                'txns': <Transaction>[],
                'budgets': <Budget>[],
                'goals': <Goal>[]
              };

              final double totalBalance = metrics['balance'];
              final double totalIncome = metrics['income'];
              final double totalExpense = metrics['expense'];
              final List<Transaction> recentTxns = metrics['txns'];
              final List<Budget> budgets = metrics['budgets'];
              final List<Goal> goals = metrics['goals'];

              return Stack(
                children: [
                  // Smooth purple neon blur spot at the top left
                  Positioned(
                    top: -size.height * 0.15,
                    left: -size.width * 0.15,
                    child: Container(
                      width: size.width * 0.7,
                      height: size.width * 0.7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary.withOpacity(isDark ? 0.12 : 0.04),
                      ),
                    ),
                  ),

                  SafeArea(
                    child: RefreshIndicator(
                      onRefresh: () async {
                        ref.read(dataRefreshProvider.notifier).triggerRefresh();
                      },
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 16.0, bottom: 120.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // 1. Dashboard Custom Header App Bar
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 24,
                                      backgroundImage: NetworkImage(user.avatarUrl ?? 
                                        'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&q=80&w=200'),
                                    ),
                                    const SizedBox(width: 12),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Hello,', style: Theme.of(context).textTheme.bodyMedium),
                                        Text(
                                          user.name ?? 'Guest User',
                                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    // Notification Badge Bel Icon
                                    IconButton(
                                      style: IconButton.styleFrom(
                                        backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                        side: BorderSide(color: isDark ? AppColors.darkGlassBorder : Colors.black12, width: 1),
                                      ),
                                      icon: unreadCount > 0
                                          ? Badge(
                                              label: Text(unreadCount.toString()),
                                              child: const Icon(Icons.notifications_none_rounded),
                                            )
                                          : const Icon(Icons.notifications_none_rounded),
                                      onPressed: () {
                                        showModalBottomSheet(
                                          context: context,
                                          backgroundColor: Colors.transparent,
                                          builder: (context) => const NotificationBellSheet(),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 28),

                            // 2. Total Wallet Balance Header Card
                            GlassCard(
                              blur: 25,
                              opacity: 0.15,
                              borderRadius: 32,
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(Icons.account_balance_wallet_outlined, 
                                            size: 20, color: isDark ? Colors.white70 : Colors.black54),
                                          const SizedBox(width: 8),
                                          Text(
                                            'TOTAL WALLET BALANCE',
                                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                              fontWeight: FontWeight.w600,
                                              letterSpacing: 0.5,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                      IconButton(
                                        icon: Icon(
                                          _isBalanceVisible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                          size: 20,
                                          color: isDark ? Colors.white54 : Colors.black45,
                                        ),
                                        onPressed: () {
                                          setState(() {
                                            _isBalanceVisible = !_isBalanceVisible;
                                          });
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  
                                  // Giant animated style balance amount
                                  Text(
                                    _isBalanceVisible 
                                        ? '$currency${totalBalance.toStringAsFixed(2)}' 
                                        : '••••••',
                                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 36,
                                      letterSpacing: -1,
                                    ),
                                  ),
                                  const SizedBox(height: 24),

                                  // Income & Expense row with neon indicator glows
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: AppColors.income.withOpacity(0.1),
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(Icons.arrow_downward, color: AppColors.income, size: 16),
                                            ),
                                            const SizedBox(width: 8),
                                            Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                const Text('Income', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                                Text(
                                                  '$currency${totalIncome.toStringAsFixed(0)}',
                                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(width: 1, height: 32, color: isDark ? Colors.white12 : Colors.black12),
                                      Expanded(
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.end,
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: AppColors.expense.withOpacity(0.1),
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(Icons.arrow_upward, color: AppColors.expense, size: 16),
                                            ),
                                            const SizedBox(width: 8),
                                            Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                const Text('Expenses', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                                Text(
                                                  '$currency${totalExpense.toStringAsFixed(0)}',
                                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 28),

                            // 3. AI Financial Insights Banner
                            _buildAiInsightsWidget(totalIncome, totalExpense, currency),
                            const SizedBox(height: 28),

                            // 4. Budgets and Limits Progress Tracker
                            if (budgets.isNotEmpty) ...[
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Active Budgets', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                                  TextButton(
                                    onPressed: () {},
                                    child: const Text('Manage', style: TextStyle(color: AppColors.primary)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              ...budgets.map((b) => _buildBudgetProgressCard(b, currency)),
                              const SizedBox(height: 24),
                            ],

                            // 5. Goals Milestones Tracker
                            if (goals.isNotEmpty) ...[
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Savings Goals', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                                  TextButton(
                                    onPressed: () {},
                                    child: const Text('Add Goal', style: TextStyle(color: AppColors.primary)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                height: 160,
                                child: ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: goals.length,
                                  itemBuilder: (context, index) {
                                    return _buildGoalCard(goals[index], currency);
                                  },
                                ),
                              ),
                              const SizedBox(height: 24),
                            ],

                            // 6. Recent Transaction Logs
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Recent Transactions', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                                TextButton(
                                  onPressed: () {},
                                  child: const Text('See All', style: TextStyle(color: AppColors.primary)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (recentTxns.isEmpty)
                              const Padding(
                                padding: EdgeInsets.all(24.0),
                                child: Center(child: Text("No transactions recorded yet")),
                              )
                            else
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: recentTxns.length > 4 ? 4 : recentTxns.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  return _buildTransactionRow(recentTxns[index], currency);
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
        loading: () => const DashboardSkeleton(),
        error: (err, _) => Center(child: Text("Load error: ${err.toString()}")),
      ),
    );
  }

  // --- BUSINESS METRICS LOGIC ---
  Future<Map<String, dynamic>> _calculateMetrics() async {
    final repo = ref.read(financeRepositoryProvider);
    final txns = await repo.getTransactions();
    final budgets = await repo.getBudgets();
    final goals = await repo.getGoals();
    
    double startingBalance = 0.0;
    try {
      final user = await repo.getUserProfile();
      startingBalance = user.monthlyBudget;
    } catch (_) {
      startingBalance = repo.currentUser?.monthlyBudget ?? 0.0;
    }

    double income = 0;
    double expense = 0;
    
    for (var t in txns) {
      if (t.type == TransactionType.income) {
        income += t.amount;
      } else {
        expense += t.amount;
      }
    }
    
    return {
      'balance': startingBalance + income - expense,
      'income': income,
      'expense': expense,
      'txns': txns,
      'budgets': budgets,
      'goals': goals,
    };
  }

  // --- DYNAMIC AI INSIGHT GENERATOR ---
  Widget _buildAiInsightsWidget(double income, double expense, String currency) {
    final savings = income - expense;
    final percentUsed = income > 0 ? (expense / income) * 100 : 0.0;
    
    String message = "Add some transaction records to unlock ExpenseIQ smart AI budgeting tips!";
    IconData icon = Icons.lightbulb_outline;
    
    if (income > 0) {
      if (percentUsed > 80) {
        message = "Caution! You've spent ${percentUsed.toStringAsFixed(0)}% of your earnings. We suggest locking non-essential shopping budgets.";
        icon = Icons.warning_amber_rounded;
      } else if (savings > 1000) {
        message = "Phenomenal job! You saved $currency${savings.toStringAsFixed(0)} this month. Move 15% to your Electric Bike goal to achieve it 12 days early.";
        icon = Icons.insights_rounded;
      } else {
        message = "Your financial cash flow looks healthy! You are currently saving ${ (100 - percentUsed).toStringAsFixed(0)}% of your salary.";
        icon = Icons.check_circle_outline_rounded;
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withOpacity(0.2), width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'EXPENSEIQ FINANCIAL INSIGHTS',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: const TextStyle(fontSize: 13, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- BUDGET WIDGETS ---
  Widget _buildBudgetProgressCard(Budget budget, String currency) {
    // Dynamically query actual spending in this category
    return FutureBuilder<double>(
      future: _getCategorySpending(budget.categoryId),
      builder: (context, snapshot) {
        final spent = snapshot.data ?? 0.0;
        final percent = budget.amount > 0 ? (spent / budget.amount) : 0.0;
        final isBreached = spent >= budget.amount;
        final isDark = Theme.of(context).brightness == Brightness.dark;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isBreached 
                  ? AppColors.expense.withOpacity(0.3) 
                  : (isDark ? AppColors.darkGlassBorder : Colors.black12),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: (budget.category?.color != null 
                              ? Color(int.parse(budget.category!.color.replaceAll('#', '0xFF')))
                              : AppColors.primary).withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.folder_open_outlined, size: 16),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        budget.category?.name ?? 'Category Budget',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  Text(
                    '$currency${spent.toStringAsFixed(0)} / $currency${budget.amount.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isBreached ? AppColors.expense : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: percent > 1.0 ? 1.0 : percent,
                  minHeight: 6,
                  backgroundColor: isDark ? Colors.white10 : Colors.black12,
                  color: isBreached 
                      ? AppColors.expense 
                      : (percent > 0.8 ? AppColors.accent : AppColors.primary),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<double> _getCategorySpending(String? catId) async {
    if (catId == null) return 0.0;
    final repo = ref.read(financeRepositoryProvider);
    final txns = await repo.getTransactions(type: 'expense', categoryId: catId);
    return txns.fold<double>(0.0, (sum, item) => sum + item.amount);
  }

  // --- GOAL CARD WIDGET ---
  Widget _buildGoalCard(Goal goal, String currency) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final progress = goal.targetAmount > 0 ? (goal.currentAmount / goal.targetAmount) : 0.0;

    return Container(
      width: 200,
      margin: const EdgeInsets.only(right: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? AppColors.darkGlassBorder : Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.stars, color: AppColors.accent, size: 24),
          const Spacer(),
          Text(
            goal.name,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            '$currency${goal.currentAmount.toStringAsFixed(0)} saved',
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: isDark ? Colors.white10 : Colors.black12,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.bottomRight,
            child: Text(
              '${(progress * 100).toStringAsFixed(0)}%',
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.accent),
            ),
          ),
        ],
      ),
    );
  }

  // --- TRANSACTION LIST ROW ---
  Widget _buildTransactionRow(Transaction txn, String currency) {
    final isIncome = txn.type == TransactionType.income;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isIncome ? AppColors.income : AppColors.expense;
    final iconColor = txn.category?.color != null 
        ? Color(int.parse(txn.category!.color.replaceAll('#', '0xFF'))) 
        : AppColors.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? AppColors.darkGlassBorder : Colors.black12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isIncome ? Icons.arrow_downward : Icons.arrow_upward,
              color: iconColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  txn.notes ?? txn.category?.name ?? 'Transaction',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  txn.category?.name ?? 'Other',
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isIncome ? '+' : '-'}$currency${txn.amount.toStringAsFixed(2)}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: color,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${txn.date.day}/${txn.date.month}',
                style: const TextStyle(color: Colors.grey, fontSize: 10),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// --- DASHBOARD SHIMMER SKELETON LOADER ---
class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const ShimmerLoader(width: 48, height: 48, borderRadius: 24),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        ShimmerLoader(width: 50, height: 12),
                        SizedBox(height: 8),
                        ShimmerLoader(width: 100, height: 16),
                      ],
                    ),
                  ],
                ),
                const ShimmerLoader(width: 44, height: 44, borderRadius: 14),
              ],
            ),
            const SizedBox(height: 28),
            const ShimmerLoader(width: double.infinity, height: 180, borderRadius: 32),
            const SizedBox(height: 28),
            const ShimmerLoader(width: double.infinity, height: 60, borderRadius: 20),
            const SizedBox(height: 28),
            const ShimmerLoader(width: 120, height: 20),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                itemCount: 3,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, __) => const ShimmerLoader(width: double.infinity, height: 68, borderRadius: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
