import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/animated_button.dart';
import '../../../core/providers/finance_provider.dart';
import '../../../core/models/financial_models.dart';

class AddTransactionSheet extends ConsumerStatefulWidget {
  const AddTransactionSheet({super.key});

  @override
  ConsumerState<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends ConsumerState<AddTransactionSheet> {
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  
  TransactionType _selectedType = TransactionType.expense;
  Category? _selectedCategory;
  DateTime _selectedDate = DateTime.now();
  String _paymentMethod = 'UPI';

  List<Category> _availableCategories = [];
  bool _isLoading = false;

  final List<Map<String, String>> _categoryColors = [
    {'name': 'Emerald', 'hex': '#10B981'},
    {'name': 'Teal', 'hex': '#06B6D4'},
    {'name': 'Indigo', 'hex': '#6366F1'},
    {'name': 'Purple', 'hex': '#8B5CF6'},
    {'name': 'Rose', 'hex': '#F43F5E'},
    {'name': 'Orange', 'hex': '#F59E0B'},
    {'name': 'Slate', 'hex': '#64748B'},
  ];

  Future<void> _showAddCategoryDialog() async {
    final nameController = TextEditingController();
    String selectedColorHex = '#10B981'; // Emerald default

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF0F172A),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              title: const Text('Add Custom Category', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: nameController,
                    autofocus: true,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Category Name',
                      labelStyle: const TextStyle(color: Colors.grey),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: Colors.white24),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.primary),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text('SELECT COLOR', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _categoryColors.map((colorMap) {
                      final hex = colorMap['hex']!;
                      final isSelected = selectedColorHex == hex;
                      final color = Color(int.parse(hex.replaceAll('#', '0xFF')));

                      return GestureDetector(
                        onTap: () {
                          setDialogState(() {
                            selectedColorHex = hex;
                          });
                        },
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected ? Colors.white : Colors.transparent,
                              width: 2.5,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () async {
                    final name = nameController.text.trim();
                    if (name.isEmpty) return;

                    Navigator.pop(context); // Close dialog
                    setState(() => _isLoading = true);

                    try {
                      final repo = ref.read(financeRepositoryProvider);
                      final newCat = Category(
                        id: '',
                        userId: repo.currentUser?.id,
                        name: name,
                        type: _selectedType,
                        icon: 'help',
                        color: selectedColorHex,
                      );

                      final savedCat = await repo.createCategory(newCat);
                      
                      // Refresh categories list
                      await _loadCategories();
                      
                      // Select the newly created custom category
                      setState(() {
                        _selectedCategory = _availableCategories.firstWhere(
                          (c) => c.id == savedCat.id,
                          orElse: () => savedCat,
                        );
                      });
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Error creating category: $e"), backgroundColor: AppColors.expense),
                      );
                    } finally {
                      setState(() => _isLoading = false);
                    }
                  },
                  child: const Text('Create', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final repo = ref.read(financeRepositoryProvider);
      var cats = await repo.getCategories();
      
      if (cats.isEmpty) {
        cats = [
          Category(id: 'local-c1', name: 'Salary', type: TransactionType.income, icon: 'work', color: '#10B981'),
          Category(id: 'local-c2', name: 'Freelance', type: TransactionType.income, icon: 'computer', color: '#3B82F6'),
          Category(id: 'local-c3', name: 'Food', type: TransactionType.expense, icon: 'restaurant', color: '#EF4444'),
          Category(id: 'local-c4', name: 'Rent', type: TransactionType.expense, icon: 'home', color: '#F59E0B'),
          Category(id: 'local-c5', name: 'Shopping', type: TransactionType.expense, icon: 'shopping_bag', color: '#EC4899'),
          Category(id: 'local-c6', name: 'Bills', type: TransactionType.expense, icon: 'receipt_long', color: '#64748B'),
        ];
      }
      
      setState(() {
        _availableCategories = cats;
        final matching = cats.where((c) => c.type == _selectedType).toList();
        if (matching.isNotEmpty) {
          _selectedCategory = matching[0];
        } else if (cats.isNotEmpty) {
          _selectedCategory = cats[0];
        } else {
          _selectedCategory = null;
        }
      });
    } catch (e) {
      debugPrint("Error loading categories: $e");
    }
  }


  void _onTypeChanged(TransactionType type) {
    setState(() {
      _selectedType = type;
      final matching = _availableCategories.where((c) => c.type == type).toList();
      if (matching.isNotEmpty) {
        _selectedCategory = matching[0];
      } else if (_availableCategories.isNotEmpty) {
        _selectedCategory = _availableCategories[0];
      } else {
        _selectedCategory = null;
      }
    });
  }


  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _saveTransaction() async {
    final amountText = _amountController.text.trim();
    final amount = double.tryParse(amountText);
    
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter a valid amount"), backgroundColor: AppColors.expense),
      );
      return;
    }

    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a category"), backgroundColor: AppColors.expense),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final repo = ref.read(financeRepositoryProvider);
      final currency = ref.read(currencyProvider);
      final newTxn = Transaction(
        id: '',
        userId: repo.currentUser?.id ?? 'mock-user-123',
        categoryId: _selectedCategory!.id,
        amount: amount,
        type: _selectedType,
        date: _selectedDate,
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
        paymentMethod: _paymentMethod,
        isRecurring: false,
        recurrencePeriod: 'none',
      );

      await repo.createTransaction(newTxn);

      // Trigger global state refresh
      ref.read(dataRefreshProvider.notifier).triggerRefresh();
      
      if (!mounted) return;
      Navigator.pop(context);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Transaction added: $currency${amount.toStringAsFixed(2)}"),
          backgroundColor: AppColors.income,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error saving: ${e.toString()}"), backgroundColor: AppColors.expense),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currency = ref.watch(currencyProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filteredCategories = _availableCategories.where((c) => c.type == _selectedType).toList();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: GlassCard(
        blur: 20,
        opacity: 0.16,
        borderRadius: 30,
        padding: const EdgeInsets.only(top: 16, left: 24, right: 24, bottom: 32),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            // Slide Handle Indicator
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : Colors.black12,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Tab bar switcher (Income/Expense Tabs)
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _onTypeChanged(TransactionType.expense),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        gradient: _selectedType == TransactionType.expense ? AppColors.expenseGradient : null,
                        color: _selectedType == TransactionType.expense ? null : (isDark ? Colors.white10 : Colors.black12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Text(
                          'Expense',
                          style: TextStyle(
                            color: _selectedType == TransactionType.expense ? Colors.white : Colors.grey,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () => _onTypeChanged(TransactionType.income),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        gradient: _selectedType == TransactionType.income ? AppColors.incomeGradient : null,
                        color: _selectedType == TransactionType.income ? null : (isDark ? Colors.white10 : Colors.black12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Text(
                          'Income',
                          style: TextStyle(
                            color: _selectedType == TransactionType.income ? Colors.white : Colors.grey,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Big Numeric Input field for Amount
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(currency, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.primary)),
                const SizedBox(width: 4),
                SizedBox(
                  width: 180,
                  child: TextFormField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, letterSpacing: -1),
                    decoration: const InputDecoration(
                      hintText: '0.00',
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Horizontal Scrollable Category Picker List
            const Text('SELECT CATEGORY', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
            const SizedBox(height: 12),
            SizedBox(
              height: 72,
              child: filteredCategories.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: filteredCategories.length + 1,
                      itemBuilder: (context, index) {
                        if (index == filteredCategories.length) {
                          return GestureDetector(
                            onTap: _showAddCategoryDialog,
                            child: Container(
                              width: 68,
                              margin: const EdgeInsets.only(right: 12),
                              decoration: BoxDecoration(
                                color: Colors.transparent,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isDark ? Colors.white24 : Colors.black26,
                                  width: 1.5,
                                  style: BorderStyle.solid,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.add_rounded,
                                    color: AppColors.primary,
                                    size: 24,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Add Custom',
                                    style: TextStyle(
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? Colors.white60 : Colors.black54,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        final cat = filteredCategories[index];
                        final isSelected = _selectedCategory?.id == cat.id;
                        final color = Color(int.parse(cat.color.replaceAll('#', '0xFF')));

                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedCategory = cat;
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 68,
                            margin: const EdgeInsets.only(right: 12),
                            decoration: BoxDecoration(
                              color: isSelected ? color.withOpacity(0.15) : Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isSelected ? color : (isDark ? Colors.white10 : Colors.black12),
                                width: 1.5,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  cat.type == TransactionType.income ? Icons.arrow_downward : Icons.arrow_upward,
                                  color: color,
                                  size: 20,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  cat.name,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                    color: isDark ? Colors.white70 : Colors.black87,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 24),

            // Date picker & Payment Method Selectors Row
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _pickDate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkSurface : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: isDark ? AppColors.darkGlassBorder : Colors.black12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Icon(Icons.calendar_today_outlined, size: 16, color: Colors.grey),
                          Text(
                            DateFormat('dd MMM').format(_selectedDate),
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkSurface : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: isDark ? AppColors.darkGlassBorder : Colors.black12),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _paymentMethod,
                        isExpanded: true,
                        style: TextStyle(
                          color: isDark ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                        items: ['Cash', 'Card', 'UPI', 'Bank Transfer', 'Other']
                            .map((e) => DropdownMenuItem(
                                  value: e,
                                  child: Text(e),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _paymentMethod = val;
                            });
                          }
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Notes / Description Box
            TextFormField(
              controller: _notesController,
              decoration: InputDecoration(
                hintText: 'Add description notes...',
                prefixIcon: const Icon(Icons.edit_note),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 28),

            // Save Transaction Button
            AnimatedButton(
              onTap: _isLoading ? () {} : _saveTransaction,
              child: Container(
                height: 56,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    )
                  ],
                ),
                child: Center(
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          'Save Transaction',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
}
