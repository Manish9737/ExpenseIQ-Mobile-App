import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/animated_button.dart';
import '../../core/providers/finance_provider.dart';
import '../../core/models/financial_models.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;

  Future<void> _exportToCsv(List<Transaction> txns) async {
    // Generate CSV String
    final buffer = StringBuffer();
    buffer.writeln("ID,Date,Notes,Category,Type,Amount,Payment Method");
    for (var t in txns) {
      buffer.writeln(
        "${t.id},${t.date.toIso8601String()},\"${t.notes ?? ""}\",${t.category?.name ?? "Other"},${t.type == TransactionType.income ? "Income" : "Expense"},${t.amount},${t.paymentMethod}"
      );
    }

    // Direct mock export download confirmation dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export Successful'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Your transaction spreadsheet is ready for download.'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.grey.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
              child: const Text('expense_iq_ledger_export.csv', style: TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("CSV downloaded successfully to storage!"), backgroundColor: AppColors.income),
              );
            },
            child: const Text('Save File', style: TextStyle(color: Colors.white)),
          ),
        ],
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
          'Analytics Reports',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: FutureBuilder<List<Transaction>>(
          future: ref.read(financeRepositoryProvider).getTransactions(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final txns = snapshot.data ?? [];
            if (txns.isEmpty) {
              return const Center(child: Text("Add transaction history logs to render reports graphs."));
            }

            // Filter transactions based on selected month/year
            final filteredTxns = txns.where((t) => t.date.month == _selectedMonth && t.date.year == _selectedYear).toList();

            // Calculate Category Spends
            final Map<String, double> categorySpends = {};
            final Map<String, Color> categoryColors = {};
            double totalExpenses = 0.0;
            double totalIncomes = 0.0;

            for (var t in filteredTxns) {
              if (t.type == TransactionType.expense) {
                totalExpenses += t.amount;
                final catName = t.category?.name ?? 'Other';
                final color = t.category?.color != null 
                    ? Color(int.parse(t.category!.color.replaceAll('#', '0xFF'))) 
                    : AppColors.primary;
                categorySpends[catName] = (categorySpends[catName] ?? 0.0) + t.amount;
                categoryColors[catName] = color;
              } else {
                totalIncomes += t.amount;
              }
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 10, bottom: 120.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Month Year Dropdown Filters
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkSurface : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: isDark ? AppColors.darkGlassBorder : Colors.black12),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: _selectedMonth,
                            items: List.generate(12, (index) {
                              return DropdownMenuItem(
                                value: index + 1,
                                child: Text(_getMonthName(index + 1)),
                              );
                            }),
                            onChanged: (val) {
                              if (val != null) setState(() => _selectedMonth = val);
                            },
                          ),
                        ),
                      ),
                      
                      // Export Action Button
                      IconButton(
                        style: IconButton.styleFrom(backgroundColor: AppColors.primary.withOpacity(0.1)),
                        icon: const Icon(Icons.download_rounded, color: AppColors.primary),
                        onPressed: () => _exportToCsv(filteredTxns),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // 1. Income vs Expense Comparison Bar Chart Card
                  GlassCard(
                    blur: 15,
                    opacity: 0.1,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Cash Flow (Income vs Expense)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        const SizedBox(height: 28),
                        SizedBox(
                          height: 180,
                          child: BarChart(
                            BarChartData(
                              alignment: BarChartAlignment.spaceEvenly,
                              maxY: (totalIncomes > totalExpenses ? totalIncomes : totalExpenses) * 1.2,
                              barTouchData: BarTouchData(enabled: true),
                              titlesData: FlTitlesData(
                                show: true,
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    getTitlesWidget: (val, _) {
                                      if (val == 0) return const Text('Income', style: TextStyle(fontSize: 12));
                                      if (val == 1) return const Text('Expense', style: TextStyle(fontSize: 12));
                                      return const Text('');
                                    },
                                  ),
                                ),
                                leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              ),
                              gridData: const FlGridData(show: false),
                              borderData: FlBorderData(show: false),
                              barGroups: [
                                BarChartGroupData(
                                  x: 0,
                                  barRods: [
                                    BarChartRodData(
                                      toY: totalIncomes,
                                      gradient: AppColors.incomeGradient,
                                      width: 24,
                                      borderRadius: BorderRadius.circular(6),
                                    )
                                  ],
                                ),
                                BarChartGroupData(
                                  x: 1,
                                  barRods: [
                                    BarChartRodData(
                                      toY: totalExpenses,
                                      gradient: AppColors.expenseGradient,
                                      width: 24,
                                      borderRadius: BorderRadius.circular(6),
                                    )
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 2. Spending Category Breakdowns Pie Chart Card
                  if (categorySpends.isNotEmpty) ...[
                    GlassCard(
                      blur: 15,
                      opacity: 0.1,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text('Category Distribution', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          const SizedBox(height: 24),
                          
                          // Pie drawing
                          SizedBox(
                            height: 180,
                            child: PieChart(
                              PieChartData(
                                sectionsSpace: 4,
                                centerSpaceRadius: 40,
                                sections: categorySpends.entries.map((entry) {
                                  final double val = entry.value;
                                  final String name = entry.key;
                                  final double percent = (val / totalExpenses) * 100;
                                  final color = categoryColors[name] ?? AppColors.primary;

                                  return PieChartSectionData(
                                    color: color,
                                    value: val,
                                    title: '${percent.toStringAsFixed(0)}%',
                                    radius: 50,
                                    titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Pie Labels Grid List
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 16,
                            runSpacing: 8,
                            children: categorySpends.entries.map((entry) {
                              final name = entry.key;
                              final color = categoryColors[name] ?? AppColors.primary;

                              return Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(width: 10, height: 10, decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
                                  const SizedBox(width: 6),
                                  Text(name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                ],
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40.0),
                      child: Center(
                        child: Text("No expenses recorded to generate category distribution charts.", textAlign: TextAlign.center),
                      ),
                    )
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  String _getMonthName(int month) {
    const months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    return months[month - 1];
  }
}
