import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/animated_button.dart';
import '../../core/providers/finance_provider.dart';
import '../../core/models/financial_models.dart';
import '../../core/services/finance_repository.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = false;
  
  List<UserProfile> _users = [];
  List<Transaction> _transactions = [];
  
  final _broadcastTitleController = TextEditingController();
  final _broadcastMessageController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadAdminData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _broadcastTitleController.dispose();
    _broadcastMessageController.dispose();
    super.dispose();
  }

  Future<void> _loadAdminData() async {
    setState(() => _isLoading = true);
    try {
      final repo = ref.read(financeRepositoryProvider);
      final usersData = await repo.getAllProfiles();
      final txnsData = await repo.getAllTransactions();
      
      setState(() {
        _users = usersData;
        _transactions = txnsData;
      });
    } catch (e) {
      debugPrint("Error loading admin data: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleUserRole(UserProfile user) async {
    final newRole = user.role == 'admin' ? 'user' : 'admin';
    setState(() => _isLoading = true);
    
    try {
      final repo = ref.read(financeRepositoryProvider);
      await repo.updateUserRole(user.id, newRole);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Role updated for ${user.name ?? user.email}: $newRole"),
          backgroundColor: AppColors.income,
        ),
      );
      await _loadAdminData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error updating role: $e"), backgroundColor: AppColors.expense),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteUser(UserProfile user) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0F172A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Delete User", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Text(
          "Are you sure you want to completely delete ${user.name ?? user.email} and all their related transactions, budgets, and goals? This action is irreversible.",
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.expense),
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete Account", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isLoading = true);
      try {
        final repo = ref.read(financeRepositoryProvider);
        await repo.deleteUserAccount(user.id);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("User account terminated successfully"), backgroundColor: AppColors.income),
        );
        await _loadAdminData();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error deleting user: $e"), backgroundColor: AppColors.expense),
        );
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _deleteTransaction(String id) async {
    setState(() => _isLoading = true);
    try {
      final repo = ref.read(financeRepositoryProvider);
      await repo.deleteTransactionAdmin(id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Transaction deleted successfully"), backgroundColor: AppColors.income),
      );
      await _loadAdminData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error deleting: $e"), backgroundColor: AppColors.expense),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _broadcastNotification() async {
    final title = _broadcastTitleController.text.trim();
    final message = _broadcastMessageController.text.trim();

    if (title.isEmpty || message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill out both title and message"), backgroundColor: AppColors.expense),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final client = Supabase.instance.client;
      // Get all profiles to insert notifications globally
      final repo = ref.read(financeRepositoryProvider);
      final profiles = await repo.getAllProfiles();

      // Insert notification rows for all active platform users
      final notifications = profiles.map((p) => {
        'user_id': p.id,
        'title': title,
        'message': message,
        'type': 'system',
        'is_read': false,
      }).toList();

      await client.from('notifications').insert(notifications);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("System alert broadcasted to ${profiles.length} users!"), backgroundColor: AppColors.income),
      );

      _broadcastTitleController.clear();
      _broadcastMessageController.clear();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Broadcast failed: $e"), backgroundColor: AppColors.expense),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // Calculate global metrics
    final totalSpending = _transactions
        .where((t) => t.type == TransactionType.expense)
        .fold(0.0, (sum, t) => sum + t.amount);
    final totalTransactionsCount = _transactions.length;
    final totalUsersCount = _users.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('ExpenseIQ Core Admin', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadAdminData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 10),
                  
                  // Global Analytics Overview Card
                  GlassCard(
                    blur: 15,
                    opacity: 0.08,
                    borderRadius: 20,
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildMetricCol('ACTIVE USERS', totalUsersCount.toString(), Icons.people_outline_rounded),
                        Container(width: 1, height: 40, color: Colors.white12),
                        _buildMetricCol('TOTAL TXNS', totalTransactionsCount.toString(), Icons.swap_horiz_rounded),
                        Container(width: 1, height: 40, color: Colors.white12),
                        _buildMetricCol(
                          'TOTAL SPENT',
                          '\$${NumberFormat('#,##0', 'en_US').format(totalSpending)}',
                          Icons.trending_down_rounded,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Custom Glass Tab bar switcher
                  Container(
                    height: 48,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white10 : Colors.black12,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      indicator: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      labelColor: Colors.white,
                      unselectedLabelColor: Colors.grey,
                      labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      tabs: const [
                        Tab(text: 'Users'),
                        Tab(text: 'Ledger'),
                        Tab(text: 'Alerts'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Tab Views Panel
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildUsersTab(isDark),
                        _buildLedgerTab(isDark),
                        _buildAlertsTab(isDark),
                      ],
                    ),
                  ),
                  const SizedBox(height: 90), // Bottom padding for floating navigation shell
                ],
              ),
            ),
    );
  }

  Widget _buildMetricCol(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: AppColors.primary, size: 20),
        const SizedBox(height: 6),
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: Colors.grey, letterSpacing: 0.5)),
      ],
    );
  }

  Widget _buildUsersTab(bool isDark) {
    if (_users.isEmpty) {
      return const Center(child: Text("No registered users found.", style: TextStyle(color: Colors.grey)));
    }

    return ListView.builder(
      itemCount: _users.length,
      itemBuilder: (context, index) {
        final user = _users[index];
        final isUserAdmin = user.role == 'admin';

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          child: GlassCard(
            blur: 10,
            opacity: 0.05,
            borderRadius: 16,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.primary.withOpacity(0.2),
                  backgroundImage: user.avatarUrl != null ? NetworkImage(user.avatarUrl!) : null,
                  child: user.avatarUrl == null
                      ? Text(
                          (user.name ?? user.email).substring(0, 1).toUpperCase(),
                          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              user.name ?? 'New Member',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: isUserAdmin ? AppColors.income.withOpacity(0.2) : Colors.white10,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              user.role.toUpperCase(),
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: isUserAdmin ? AppColors.income : Colors.grey,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(user.email, style: const TextStyle(fontSize: 12, color: Colors.grey), overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                
                // Admin Actions Dropdown or buttons
                Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        isUserAdmin ? Icons.shield_rounded : Icons.shield_outlined,
                        color: isUserAdmin ? AppColors.income : Colors.grey,
                        size: 20,
                      ),
                      tooltip: 'Toggle Admin Role',
                      onPressed: () => _toggleUserRole(user),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, color: AppColors.expense, size: 20),
                      tooltip: 'Delete User Account',
                      onPressed: () => _deleteUser(user),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLedgerTab(bool isDark) {
    if (_transactions.isEmpty) {
      return const Center(child: Text("No global transactions recorded.", style: TextStyle(color: Colors.grey)));
    }

    return ListView.builder(
      itemCount: _transactions.length,
      itemBuilder: (context, index) {
        final txn = _transactions[index];
        final color = txn.type == TransactionType.income ? AppColors.income : AppColors.expense;
        final currencySymbol = '\$';

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          child: GlassCard(
            blur: 10,
            opacity: 0.05,
            borderRadius: 16,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    txn.type == TransactionType.income ? Icons.arrow_downward : Icons.arrow_upward,
                    color: color,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              txn.notes ?? 'Transaction',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            "${txn.type == TransactionType.income ? '+' : '-'}$currencySymbol${txn.amount.toStringAsFixed(2)}",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: color,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            txn.category?.name ?? 'General',
                            style: const TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            DateFormat('dd MMM yyyy').format(txn.date),
                            style: const TextStyle(fontSize: 11, color: Colors.grey),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.delete_sweep_rounded, color: AppColors.expense, size: 20),
                  onPressed: () => _deleteTransaction(txn.id),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAlertsTab(bool isDark) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'BROADCAST PLATFORM ALERT',
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 0.5),
          ),
          const SizedBox(height: 6),
          const Text(
            'Create a global alert message. Clicking broadcast will insert this alert as a system notification on every single platform user\'s dashboard!',
            style: TextStyle(fontSize: 12, color: Colors.white70, height: 1.4),
          ),
          const SizedBox(height: 24),
          
          GlassCard(
            blur: 15,
            opacity: 0.08,
            borderRadius: 20,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _broadcastTitleController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Alert Title',
                    labelStyle: const TextStyle(color: Colors.grey),
                    prefixIcon: const Icon(Icons.campaign_outlined, color: AppColors.primary),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.white24),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.primary),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _broadcastMessageController,
                  maxLines: 4,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Message Body',
                    labelStyle: const TextStyle(color: Colors.grey),
                    prefixIcon: const Padding(
                      padding: EdgeInsets.only(bottom: 56.0),
                      child: Icon(Icons.message_outlined, color: AppColors.primary),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.white24),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.primary),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                AnimatedButton(
                  onTap: _isLoading ? () {} : _broadcastNotification,
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: AppColors.premiumGradient,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: _isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.send_rounded, color: Colors.white, size: 18),
                                SizedBox(width: 8),
                                Text(
                                  'Broadcast System Alert',
                                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
