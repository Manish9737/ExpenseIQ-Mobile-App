import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/animated_button.dart';
import '../../core/providers/finance_provider.dart';
import '../../core/models/financial_models.dart';
import 'widgets/add_transaction_sheet.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  final _searchController = TextEditingController();
  
  String? _selectedTypeFilter; // null (All), 'income', 'expense'
  String? _selectedCategoryFilter; // null (All)
  List<Category> _categories = [];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    final cats = await ref.read(financeRepositoryProvider).getCategories();
    setState(() {
      _categories = cats;
    });
  }

  Future<void> _deleteTransaction(String id, double amount) async {
    final repo = ref.read(financeRepositoryProvider);
    await repo.deleteTransaction(id);
    ref.read(dataRefreshProvider.notifier).triggerRefresh();
    
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Deleted transaction of \$${amount.toStringAsFixed(2)}"),
        backgroundColor: AppColors.expense,
        action: SnackBarAction(
          label: 'Undo',
          textColor: Colors.white,
          onPressed: () {
            // Undo deleted mock logic if required, simple notification trigger
          },
        ),
      ),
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
          'Ledger History',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (context) => const AddTransactionSheet(),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Search Bar Box
              TextFormField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search descriptions or categories...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 2. Type Filter Row Chips (All, Income, Expenses)
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _buildFilterChip(null, 'All Transactions'),
                    _buildFilterChip('income', 'Income Only', icon: Icons.arrow_downward),
                    _buildFilterChip('expense', 'Expenses Only', icon: Icons.arrow_upward),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 3. Horizontal Categories Filter Row Chips
              if (_categories.isNotEmpty) ...[
                SizedBox(
                  height: 40,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        final isSelected = _selectedCategoryFilter == null;
                        return Container(
                          margin: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: const Text('All Categories'),
                            selected: isSelected,
                            onSelected: (val) {
                              setState(() {
                                _selectedCategoryFilter = null;
                              });
                            },
                          ),
                        );
                      }
                      
                      final cat = _categories[index - 1];
                      final isSelected = _selectedCategoryFilter == cat.id;
                      
                      return Container(
                        margin: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(cat.name),
                          selected: isSelected,
                          onSelected: (val) {
                            setState(() {
                              _selectedCategoryFilter = val ? cat.id : null;
                            });
                          },
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // 4. Live Ledger Transaction List
              Expanded(
                child: FutureBuilder<List<Transaction>>(
                  future: ref.read(financeRepositoryProvider).getTransactions(
                    type: _selectedTypeFilter,
                    categoryId: _selectedCategoryFilter,
                    search: _searchController.text.trim(),
                  ),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    
                    final txns = snapshot.data ?? [];

                    if (txns.isEmpty) {
                      return const Center(
                        child: Text(
                          "No transactions match your search/filter filters.",
                          style: TextStyle(color: Colors.grey),
                          textAlign: TextAlign.center,
                        ),
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.only(bottom: 100),
                      itemCount: txns.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final txn = txns[index];
                        final isIncome = txn.type == TransactionType.income;
                        final color = isIncome ? AppColors.income : AppColors.expense;
                        final iconColor = txn.category?.color != null 
                            ? Color(int.parse(txn.category!.color.replaceAll('#', '0xFF'))) 
                            : AppColors.primary;

                        // Slide-to-dismiss gesture container wrappers
                        return Dismissible(
                          key: Key(txn.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20.0),
                            decoration: BoxDecoration(
                              color: AppColors.expense,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Icon(Icons.delete_outline, color: Colors.white, size: 28),
                          ),
                          onDismissed: (_) {
                            _deleteTransaction(txn.id, txn.amount);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.darkSurface : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isDark ? AppColors.darkGlassBorder : Colors.black12,
                              ),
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
                                      Row(
                                        children: [
                                          Text(
                                            txn.category?.name ?? 'Other',
                                            style: const TextStyle(color: Colors.grey, fontSize: 11),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(width: 3, height: 3, decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.grey)),
                                          const SizedBox(width: 8),
                                          Text(
                                            txn.paymentMethod,
                                            style: const TextStyle(color: Colors.grey, fontSize: 11),
                                          ),
                                        ],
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
                                      '${txn.date.day} ${_getMonthName(txn.date.month)}',
                                      style: const TextStyle(color: Colors.grey, fontSize: 10),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String? type, String label, {IconData? icon}) {
    final isSelected = _selectedTypeFilter == type;
    
    return Container(
      margin: const EdgeInsets.only(right: 8),
      child: FilterChip(
        avatar: icon != null ? Icon(icon, size: 14, color: isSelected ? Colors.white : AppColors.primary) : null,
        label: Text(label),
        selected: isSelected,
        onSelected: (val) {
          setState(() {
            _selectedTypeFilter = val ? type : null;
          });
        },
      ),
    );
  }

  String _getMonthName(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month - 1];
  }
}
