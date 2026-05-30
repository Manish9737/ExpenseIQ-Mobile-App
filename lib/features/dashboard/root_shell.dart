import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/providers/finance_provider.dart';
import 'dashboard_screen.dart';
import '../transactions/transactions_screen.dart';
import '../budgets/budgets_screen.dart';
import '../reports/reports_screen.dart';
import '../profile/profile_screen.dart';
import '../admin/admin_dashboard_screen.dart';
import '../transactions/widgets/add_transaction_sheet.dart';

class RootShell extends ConsumerStatefulWidget {
  const RootShell({super.key});

  @override
  ConsumerState<RootShell> createState() => _RootShellState();
}

class _RootShellState extends ConsumerState<RootShell> {
  int _selectedIndex = 0;

  void _showAddTransactionSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AddTransactionSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Watch global auth state to dynamically read user roles
    final authState = ref.watch(authStateProvider);
    final user = authState.valueOrNull;
    final isAdmin = user?.role == 'admin';

    // Dynamically compile screens array depending on active role permissions
    final screens = [
      const DashboardScreen(),
      const TransactionsScreen(),
      isAdmin ? const AdminDashboardScreen() : const BudgetsScreen(),
      const ReportsScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: Stack(
        children: [
          // Render current screen
          Positioned.fill(
            child: IndexedStack(
              index: _selectedIndex,
              children: screens,
            ),
          ),
          
          // Floating Bottom Navigation Glass Card
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: GlassCard(
              blur: 20,
              opacity: 0.12,
              borderRadius: 28,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNavItem(0, Icons.grid_view_rounded, 'Home'),
                  _buildNavItem(1, Icons.swap_horiz_rounded, 'History'),
                  
                  // Floating Add Action Button in equal-width column
                  Expanded(
                    child: InkWell(
                      onTap: _showAddTransactionSheet,
                      splashColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: AppColors.premiumGradient,
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0x336366F1),
                                  blurRadius: 8,
                                  offset: Offset(0, 3),
                                )
                              ],
                            ),
                            child: const Icon(
                              Icons.add,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Add',
                            style: TextStyle(
                              color: isDark ? Colors.white54 : Colors.black45,
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const SizedBox(height: 7), // Aligns vertically with selected dot indicators
                        ],
                      ),
                    ),
                  ),
                  
                  // Dynamically inject budgets or administrative tab shield depending on active role permissions
                  _buildNavItem(
                    2,
                    isAdmin ? Icons.admin_panel_settings_rounded : Icons.account_balance_wallet_rounded,
                    isAdmin ? 'Admin' : 'Budgets',
                  ),

                  _buildNavItem(3, Icons.analytics_outlined, 'Reports'),
                  _buildNavItem(4, Icons.person_outline_rounded, 'Profile'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final isSelected = _selectedIndex == index;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedIndex = index;
          });
        },
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected 
                  ? AppColors.primary 
                  : (isDark ? Colors.white54 : Colors.black45),
              size: 20,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isSelected 
                    ? AppColors.primary 
                    : (isDark ? Colors.white54 : Colors.black45),
                fontSize: 9,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(height: 3),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: isSelected ? 4 : 0,
              height: 4,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
