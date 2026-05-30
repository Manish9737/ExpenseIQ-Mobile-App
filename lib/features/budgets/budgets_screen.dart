import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/animated_button.dart';
import '../../core/providers/finance_provider.dart';
import '../../core/models/financial_models.dart';

class BudgetsScreen extends ConsumerStatefulWidget {
  const BudgetsScreen({super.key});

  @override
  ConsumerState<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends ConsumerState<BudgetsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showSetBudgetSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const SetBudgetBottomSheet(),
    );
  }

  void _showCreateGoalSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const CreateGoalBottomSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(dataRefreshProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currency = ref.watch(currencyProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Budgets & Goals',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: Colors.grey,
          tabs: const [
            Tab(text: 'Budgets'),
            Tab(text: 'Milestone Goals'),
          ],
        ),
      ),
      body: SafeArea(
        child: TabBarView(
          controller: _tabController,
          children: [
            // --- TAB 1: BUDGETS LIST ---
            _buildBudgetsTab(isDark, currency),
            
            // --- TAB 2: SAVINGS GOALS ---
            _buildGoalsTab(isDark, currency),
          ],
        ),
      ),
    );
  }

  // --- BUDGETS TAB CONTENT ---
  Widget _buildBudgetsTab(bool isDark, String currency) {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header alert panel
          GlassCard(
            blur: 15,
            opacity: 0.08,
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: AppColors.primary, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Setting category budgets will warn you dynamically via notifications before you overspend.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Budgets List
          Expanded(
            child: FutureBuilder<List<Budget>>(
              future: ref.read(financeRepositoryProvider).getBudgets(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                final budgets = snapshot.data ?? [];
                
                if (budgets.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.folder_open_outlined, size: 48, color: Colors.grey),
                        const SizedBox(height: 12),
                        const Text("No active budgets created yet.", style: TextStyle(color: Colors.grey)),
                        const SizedBox(height: 24),
                        AnimatedButton(
                          onTap: _showSetBudgetSheet,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            decoration: BoxDecoration(
                              gradient: AppColors.primaryGradient,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text('Create a Budget', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  itemCount: budgets.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final b = budgets[index];
                    return _buildDetailedBudgetCard(b, currency, isDark);
                  },
                );
              },
            ),
          ),
          
          if (ref.read(dataRefreshProvider) >= 0) // Simple force rebuild binding
            Padding(
              padding: const EdgeInsets.only(bottom: 96.0),
              child: AnimatedButton(
                onTap: _showSetBudgetSheet,
                child: Container(
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Center(
                    child: Text(
                      'Configure New Budget Limit',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDetailedBudgetCard(Budget b, String currency, bool isDark) {
    return FutureBuilder<double>(
      future: _getCategorySpending(b.categoryId),
      builder: (context, snapshot) {
        final spent = snapshot.data ?? 0.0;
        final percent = b.amount > 0 ? (spent / b.amount) : 0.0;
        final isBreached = spent >= b.amount;
        final color = b.category?.color != null 
            ? Color(int.parse(b.category!.color.replaceAll('#', '0xFF'))) 
            : AppColors.primary;

        return Dismissible(
          key: Key(b.id),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20.0),
            decoration: BoxDecoration(color: AppColors.expense, borderRadius: BorderRadius.circular(20)),
            child: const Icon(Icons.delete_outline, color: Colors.white, size: 28),
          ),
          onDismissed: (_) async {
            await ref.read(financeRepositoryProvider).deleteBudget(b.id);
            ref.read(dataRefreshProvider.notifier).triggerRefresh();
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isBreached ? AppColors.expense.withOpacity(0.4) : (isDark ? AppColors.darkGlassBorder : Colors.black12),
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
                          decoration: BoxDecoration(color: color.withOpacity(0.15), shape: BoxShape.circle),
                          child: Icon(Icons.category_outlined, size: 16, color: color),
                        ),
                        const SizedBox(width: 12),
                        Text(b.category?.name ?? 'General', style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                    Text(
                      '$currency${spent.toStringAsFixed(0)} / $currency${b.amount.toStringAsFixed(0)}',
                      style: TextStyle(fontWeight: FontWeight.bold, color: isBreached ? AppColors.expense : null),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: percent > 1.0 ? 1.0 : percent,
                    minHeight: 6,
                    backgroundColor: isDark ? Colors.white10 : Colors.black12,
                    color: isBreached ? AppColors.expense : color,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isBreached ? 'Exceeded Limit!' : '${((1 - percent) * 100).toStringAsFixed(0)}% Budget Remaining',
                      style: TextStyle(fontSize: 11, color: isBreached ? AppColors.expense : Colors.grey, fontWeight: FontWeight.bold),
                    ),
                    Text('Till: ${DateFormat('dd MMM').format(b.endDate)}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                  ],
                ),
              ],
            ),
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

  // --- GOALS TAB CONTENT ---
  Widget _buildGoalsTab(bool isDark, String currency) {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: FutureBuilder<List<Goal>>(
              future: ref.read(financeRepositoryProvider).getGoals(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final goals = snapshot.data ?? [];
                
                if (goals.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.stars_outlined, size: 48, color: Colors.grey),
                        const SizedBox(height: 12),
                        const Text("No active financial goals defined.", style: TextStyle(color: Colors.grey)),
                        const SizedBox(height: 24),
                        AnimatedButton(
                          onTap: _showCreateGoalSheet,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            decoration: BoxDecoration(
                              gradient: AppColors.primaryGradient,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text('Add a Goal', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  itemCount: goals.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final g = goals[index];
                    return _buildDetailedGoalCard(g, currency, isDark);
                  },
                );
              },
            ),
          ),
          
          Padding(
            padding: const EdgeInsets.only(bottom: 96.0),
            child: AnimatedButton(
              onTap: _showCreateGoalSheet,
              child: Container(
                height: 54,
                decoration: BoxDecoration(
                  gradient: AppColors.premiumGradient,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Center(
                  child: Text(
                    'Define New Savings Goal',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailedGoalCard(Goal g, String currency, bool isDark) {
    final progress = g.targetAmount > 0 ? (g.currentAmount / g.targetAmount) : 0.0;
    
    return Dismissible(
      key: Key(g.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20.0),
        decoration: BoxDecoration(color: AppColors.expense, borderRadius: BorderRadius.circular(20)),
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 28),
      ),
      onDismissed: (_) async {
        await ref.read(financeRepositoryProvider).deleteGoal(g.id);
        ref.read(dataRefreshProvider.notifier).triggerRefresh();
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isDark ? AppColors.darkGlassBorder : Colors.black12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.stars, color: AppColors.accent, size: 22),
                    const SizedBox(width: 8),
                    Text(g.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  ],
                ),
                Text(
                  '$currency${g.currentAmount.toStringAsFixed(0)} / $currency${g.targetAmount.toStringAsFixed(0)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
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
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${(progress * 100).toStringAsFixed(0)}% Saved (${ (g.targetAmount - g.currentAmount).toStringAsFixed(0)} left)',
                  style: const TextStyle(fontSize: 11, color: AppColors.accent, fontWeight: FontWeight.bold),
                ),
                Text('Deadline: ${DateFormat('dd MMM yyyy').format(g.deadline)}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
            const SizedBox(height: 16),
            
            // Add custom contribution button inside goal
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    _showMilestoneContributionSheet(g);
                  },
                  icon: const Icon(Icons.add_circle_outline, size: 14),
                  label: const Text('Add Money', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showMilestoneContributionSheet(Goal goal) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ContributeGoalBottomSheet(goal: goal),
    );
  }
}

// -------------------------------------------------------------
// SET BUDGET BOTTOM SHEET
// -------------------------------------------------------------
class SetBudgetBottomSheet extends ConsumerStatefulWidget {
  const SetBudgetBottomSheet({super.key});

  @override
  ConsumerState<SetBudgetBottomSheet> createState() => _SetBudgetBottomSheetState();
}

class _SetBudgetBottomSheetState extends ConsumerState<SetBudgetBottomSheet> {
  final _amountController = TextEditingController();
  Category? _selectedCategory;
  List<Category> _expenseCategories = [];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      var cats = await ref.read(financeRepositoryProvider).getCategories();
      
      if (cats.isEmpty) {
        cats = [
          Category(id: 'local-c3', name: 'Food', type: TransactionType.expense, icon: 'restaurant', color: '#EF4444'),
          Category(id: 'local-c4', name: 'Rent', type: TransactionType.expense, icon: 'home', color: '#F59E0B'),
          Category(id: 'local-c5', name: 'Shopping', type: TransactionType.expense, icon: 'shopping_bag', color: '#EC4899'),
          Category(id: 'local-c6', name: 'Bills', type: TransactionType.expense, icon: 'receipt_long', color: '#64748B'),
        ];
      }
      
      setState(() {
        _expenseCategories = cats.where((c) => c.type == TransactionType.expense).toList();
        if (_expenseCategories.isNotEmpty) {
          _selectedCategory = _expenseCategories[0];
        } else {
          _selectedCategory = null;
        }
      });
    } catch (e) {
      debugPrint("Error loading categories (budget sheet): $e");
    }
  }

  Future<void> _saveBudget() async {
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter a valid budget amount"), backgroundColor: AppColors.expense),
      );
      return;
    }
    
    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a category for this budget"), backgroundColor: AppColors.expense),
      );
      return;
    }

    final repo = ref.read(financeRepositoryProvider);
    final now = DateTime.now();
    
    final b = Budget(
      id: '',
      userId: repo.currentUser?.id ?? 'mock-user-123',
      categoryId: _selectedCategory!.id,
      amount: amount,
      startDate: DateTime(now.year, now.month, 1),
      endDate: DateTime(now.year, now.month + 1, 0),
    );
    
    try {
      await repo.setBudget(b);
      ref.read(dataRefreshProvider.notifier).triggerRefresh();
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Budget limit saved successfully"), backgroundColor: AppColors.income),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error saving budget: $e"), backgroundColor: AppColors.expense),
        );
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: GlassCard(
        blur: 20,
        opacity: 0.16,
        borderRadius: 30,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Set Budget Limit', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            
            TextFormField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Monthly Limit Amount',
                prefixIcon: const Icon(Icons.monetization_on_outlined),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
            const SizedBox(height: 16),
            
            if (_expenseCategories.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isDark ? AppColors.darkGlassBorder : Colors.black12),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<Category>(
                    value: _selectedCategory,
                    isExpanded: true,
                    items: _expenseCategories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c.name)))
                        .toList(),
                    onChanged: (val) {
                      setState(() {
                        _selectedCategory = val;
                      });
                    },
                  ),
                ),
              ),
              
            const SizedBox(height: 24),
            AnimatedButton(
              onTap: _saveBudget,
              child: Container(
                height: 50,
                decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(12)),
                child: const Center(child: Text('Save Budget', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -------------------------------------------------------------
// CREATE SAVINGS GOAL BOTTOM SHEET
// -------------------------------------------------------------
class CreateGoalBottomSheet extends ConsumerStatefulWidget {
  const CreateGoalBottomSheet({super.key});

  @override
  ConsumerState<CreateGoalBottomSheet> createState() => _CreateGoalBottomSheetState();
}

class _CreateGoalBottomSheetState extends ConsumerState<CreateGoalBottomSheet> {
  final _nameController = TextEditingController();
  final _targetController = TextEditingController();
  DateTime _deadline = DateTime.now().add(const Duration(days: 90));

  Future<void> _saveGoal() async {
    final name = _nameController.text.trim();
    final target = double.tryParse(_targetController.text.trim());
    
    if (name.isEmpty || target == null || target <= 0) return;
    final repo = ref.read(financeRepositoryProvider);

    final g = Goal(
      id: '',
      userId: repo.currentUser?.id ?? 'mock-user-123',
      name: name,
      targetAmount: target,
      currentAmount: 0.0,
      deadline: _deadline,
    );

    await repo.createGoal(g);
    ref.read(dataRefreshProvider.notifier).triggerRefresh();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: GlassCard(
        blur: 20,
        opacity: 0.16,
        borderRadius: 30,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Define Financial Goal', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            
            TextFormField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Goal Name (e.g. Save for Travel)',
                prefixIcon: const Icon(Icons.stars_outlined),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
            const SizedBox(height: 16),
            
            TextFormField(
              controller: _targetController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Target Amount Required',
                prefixIcon: const Icon(Icons.monetization_on_outlined),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
            const SizedBox(height: 16),
            
            InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _deadline,
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 3650)),
                );
                if (picked != null) {
                  setState(() {
                    _deadline = picked;
                  });
                }
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade600),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Target Milestone Date', style: TextStyle(fontSize: 14)),
                    Text(DateFormat('dd MMM yyyy').format(_deadline), style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            AnimatedButton(
              onTap: _saveGoal,
              child: Container(
                height: 50,
                decoration: BoxDecoration(gradient: AppColors.premiumGradient, borderRadius: BorderRadius.circular(12)),
                child: const Center(child: Text('Create Goal', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -------------------------------------------------------------
// CONTRIBUTE TO GOAL BOTTOM SHEET (ADD MONEY)
// -------------------------------------------------------------
class ContributeGoalBottomSheet extends ConsumerStatefulWidget {
  final Goal goal;
  const ContributeGoalBottomSheet({super.key, required this.goal});

  @override
  ConsumerState<ContributeGoalBottomSheet> createState() => _ContributeGoalBottomSheetState();
}

class _ContributeGoalBottomSheetState extends ConsumerState<ContributeGoalBottomSheet> {
  final _amountController = TextEditingController();

  Future<void> _contribute() async {
    final amountText = _amountController.text.trim();
    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) return;

    final repo = ref.read(financeRepositoryProvider);
    final updatedGoal = widget.goal.copyWith(
      currentAmount: widget.goal.currentAmount + amount,
      status: (widget.goal.currentAmount + amount) >= widget.goal.targetAmount ? 'achieved' : 'active',
    );
    
    await repo.updateGoal(updatedGoal);
    ref.read(dataRefreshProvider.notifier).triggerRefresh();
    Navigator.pop(context);
    
    if (updatedGoal.status == 'achieved') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Congratulations! You've achieved your goal: ${widget.goal.name}!"),
          backgroundColor: AppColors.income,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: GlassCard(
        blur: 20,
        opacity: 0.16,
        borderRadius: 30,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Contribute: ${widget.goal.name}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            
            TextFormField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Amount to Contribute',
                prefixIcon: const Icon(Icons.monetization_on_outlined),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
            const SizedBox(height: 24),
            
            AnimatedButton(
              onTap: _contribute,
              child: Container(
                height: 50,
                decoration: BoxDecoration(gradient: AppColors.premiumGradient, borderRadius: BorderRadius.circular(12)),
                child: const Center(child: Text('Add Contribution', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
