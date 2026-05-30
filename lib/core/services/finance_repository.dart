import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' hide Category;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/financial_models.dart';

abstract class FinanceRepository {
  UserProfile? get currentUser;
  Stream<UserProfile?> get authStateChanges;
  
  Future<String> uploadAvatar(String path);

  
  Future<bool> login(String email, String password);
  Future<bool> signInWithGoogle();
  Future<bool> register(String email, String password, String name, {String role = 'user'});
  Future<void> logout();
  
  Future<UserProfile> getUserProfile();
  Future<UserProfile> updateProfile(UserProfile profile);
  
  Future<List<Category>> getCategories();
  Future<Category> createCategory(Category category);
  
  Future<List<Transaction>> getTransactions({String? type, String? categoryId, String? search});
  Future<Transaction> createTransaction(Transaction transaction);
  Future<Transaction> updateTransaction(Transaction transaction);
  Future<void> deleteTransaction(String id);
  
  Future<List<Budget>> getBudgets();
  Future<Budget> setBudget(Budget budget);
  Future<void> deleteBudget(String id);
  
  Future<List<Goal>> getGoals();
  Future<Goal> createGoal(Goal goal);
  Future<Goal> updateGoal(Goal goal);
  Future<void> deleteGoal(String id);
  
  Future<List<AppNotification>> getNotifications();
  Future<void> markNotificationRead(String id);

  // --- ADMIN PANEL API ENHANCEMENTS ---
  Future<List<UserProfile>> getAllProfiles();
  Future<UserProfile> updateUserRole(String id, String role);
  Future<void> deleteUserAccount(String id);
  Future<List<Transaction>> getAllTransactions();
  Future<void> deleteTransactionAdmin(String id);
}

class MockFinanceRepository implements FinanceRepository {
  final _uuid = const Uuid();
  UserProfile? _currentUser;
  final _authController = StreamController<UserProfile?>.broadcast();

  // Local In-Memory Storage lists
  List<Category> _categories = [];
  List<Transaction> _transactions = [];
  List<Budget> _budgets = [];
  List<Goal> _goals = [];
  List<AppNotification> _notifications = [];

  MockFinanceRepository() {
    _initMockData();
  }

  @override
  UserProfile? get currentUser => _currentUser;

  @override
  Stream<UserProfile?> get authStateChanges => _authController.stream;

  @override
  Future<String> uploadAvatar(String path) async {
    await Future.delayed(const Duration(milliseconds: 600));
    return 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?auto=format&fit=crop&q=80&w=200';
  }


  void _initMockData() {
    // 1. Create Default User
    final userId = 'mock-user-123';
    _currentUser = UserProfile(
      id: userId,
      name: 'User',
      email: 'user@finora.io',
      phone: '+1 234 567 890',
      avatarUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&q=80&w=200',
      currencyPreference: 'USD',
      languagePreference: 'en',
      themePreference: 'dark',
      monthlyBudget: 3500.00,
      createdAt: DateTime.now().subtract(const Duration(days: 30)),
      updatedAt: DateTime.now(),
    );
    _authController.add(_currentUser);

    // 2. Default System Categories
    _categories = [
      Category(id: 'c1', name: 'Salary', type: TransactionType.income, icon: 'work', color: '#10B981'),
      Category(id: 'c2', name: 'Freelance', type: TransactionType.income, icon: 'computer', color: '#3B82F6'),
      Category(id: 'c3', name: 'Investments', type: TransactionType.income, icon: 'trending_up', color: '#8B5CF6'),
      Category(id: 'c4', name: 'Food', type: TransactionType.expense, icon: 'restaurant', color: '#EF4444'),
      Category(id: 'c5', name: 'Rent', type: TransactionType.expense, icon: 'home', color: '#F59E0B'),
      Category(id: 'c6', name: 'Shopping', type: TransactionType.expense, icon: 'shopping_bag', color: '#EC4899'),
      Category(id: 'c7', name: 'Travel', type: TransactionType.expense, icon: 'flight', color: '#06B6D4'),
      Category(id: 'c8', name: 'Bills', type: TransactionType.expense, icon: 'receipt_long', color: '#64748B'),
      Category(id: 'c9', name: 'Entertainment', type: TransactionType.expense, icon: 'sports_esports', color: '#A855F7'),
    ];

    // 3. Populate Default Transactions over the last month
    final now = DateTime.now();
    _transactions = [
      Transaction(
        id: 't1',
        userId: userId,
        categoryId: 'c1',
        amount: 5000.00,
        type: TransactionType.income,
        date: now.subtract(const Duration(days: 20)),
        notes: 'Monthly Base Salary',
        paymentMethod: 'Bank Transfer',
        category: _categories[0],
      ),
      Transaction(
        id: 't2',
        userId: userId,
        categoryId: 'c2',
        amount: 1200.00,
        type: TransactionType.income,
        date: now.subtract(const Duration(days: 12)),
        notes: 'Mobile UI Design Project',
        paymentMethod: 'UPI',
        category: _categories[1],
      ),
      Transaction(
        id: 't3',
        userId: userId,
        categoryId: 'c5',
        amount: 1500.00,
        type: TransactionType.expense,
        date: now.subtract(const Duration(days: 19)),
        notes: 'Downtown Apartment Rent',
        paymentMethod: 'Bank Transfer',
        category: _categories[4],
      ),
      Transaction(
        id: 't4',
        userId: userId,
        categoryId: 'c4',
        amount: 125.50,
        type: TransactionType.expense,
        date: now.subtract(const Duration(days: 5)),
        notes: 'Weekly Grocery Shopping',
        paymentMethod: 'Card',
        category: _categories[3],
      ),
      Transaction(
        id: 't5',
        userId: userId,
        categoryId: 'c9',
        amount: 50.00,
        type: TransactionType.expense,
        date: now.subtract(const Duration(days: 2)),
        notes: 'Movie night with friends',
        paymentMethod: 'Cash',
        category: _categories[8],
      ),
      Transaction(
        id: 't6',
        userId: userId,
        categoryId: 'c6',
        amount: 349.99,
        type: TransactionType.expense,
        date: now.subtract(const Duration(days: 1)),
        notes: 'Noise-Cancelling Headphones',
        paymentMethod: 'Card',
        category: _categories[5],
      ),
      Transaction(
        id: 't7',
        userId: userId,
        categoryId: 'c4',
        amount: 45.00,
        type: TransactionType.expense,
        date: now,
        notes: 'Dinner at Pizzeria',
        paymentMethod: 'UPI',
        category: _categories[3],
      ),
    ];

    // 4. Default Budgets
    _budgets = [
      Budget(
        id: 'b1',
        userId: userId,
        categoryId: 'c4',
        amount: 500.00,
        period: 'monthly',
        startDate: DateTime(now.year, now.month, 1),
        endDate: DateTime(now.year, now.month + 1, 0),
        category: _categories[3],
      ),
      Budget(
        id: 'b2',
        userId: userId,
        categoryId: 'c6',
        amount: 800.00,
        period: 'monthly',
        startDate: DateTime(now.year, now.month, 1),
        endDate: DateTime(now.year, now.month + 1, 0),
        category: _categories[5],
      ),
    ];

    // 5. Default Financial Goals
    _goals = [
      Goal(
        id: 'g1',
        userId: userId,
        name: 'Electric Superbike',
        targetAmount: 15000.00,
        currentAmount: 4500.00,
        deadline: now.add(const Duration(days: 180)),
        status: 'active',
      ),
      Goal(
        id: 'g2',
        userId: userId,
        name: 'Euro-Trip Summer 2026',
        targetAmount: 5000.00,
        currentAmount: 3200.00,
        deadline: now.add(const Duration(days: 90)),
        status: 'active',
      ),
    ];

    // 6. Default Notifications
    _notifications = [
      AppNotification(
        id: 'n1',
        userId: userId,
        title: 'Budget Alert (Food)',
        message: 'You have used 34% of your food budget this month.',
        type: 'budget_alert',
        isRead: false,
        createdAt: now.subtract(const Duration(hours: 4)),
      ),
      AppNotification(
        id: 'n2',
        userId: userId,
        title: 'Goal Milestone Achieved!',
        message: 'Your Euro-trip savings just crossed the 60% mark. Keep it up!',
        type: 'goal_reminder',
        isRead: true,
        createdAt: now.subtract(const Duration(days: 3)),
      ),
    ];
    
    _loadFromLocal();
  }

  // --- PERSISTENCE HELPERS ---
  Future<void> _saveToLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_currentUser != null) {
        prefs.setString('mock_user', jsonEncode(_currentUser!.toJson()));
      }
      prefs.setString('mock_categories', jsonEncode(_categories.map((e) => e.toJson()).toList()));
      prefs.setString('mock_transactions', jsonEncode(_transactions.map((e) => e.toJson()).toList()));
      prefs.setString('mock_budgets', jsonEncode(_budgets.map((e) => e.toJson()).toList()));
      prefs.setString('mock_goals', jsonEncode(_goals.map((e) => e.toJson()).toList()));
      prefs.setString('mock_notifications', jsonEncode(_notifications.map((e) => e.toJson()).toList()));
    } catch (e) {
      debugPrint("SharedPreferences saving error (web/local fallback): $e");
    }
  }

  Future<void> _loadFromLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userStr = prefs.getString('mock_user');
      if (userStr != null) {
        _currentUser = UserProfile.fromJson(jsonDecode(userStr));
        _authController.add(_currentUser);
      }
      
      final catStr = prefs.getString('mock_categories');
      if (catStr != null) {
        final List dec = jsonDecode(catStr);
        _categories = dec.map((e) => Category.fromJson(e)).toList();
      }

      final txnStr = prefs.getString('mock_transactions');
      if (txnStr != null) {
        final List dec = jsonDecode(txnStr);
        _transactions = dec.map((e) {
          final t = Transaction.fromJson(e);
          final cat = _categories.firstWhere((c) => c.id == t.categoryId, orElse: () => _categories[0]);
          return t.copyWith(category: cat);
        }).toList();
      }

      final budStr = prefs.getString('mock_budgets');
      if (budStr != null) {
        final List dec = jsonDecode(budStr);
        _budgets = dec.map((e) {
          final b = Budget.fromJson(e);
          final cat = _categories.firstWhere((c) => c.id == b.categoryId, orElse: () => _categories[0]);
          return Budget(
            id: b.id,
            userId: b.userId,
            categoryId: b.categoryId,
            amount: b.amount,
            period: b.period,
            startDate: b.startDate,
            endDate: b.endDate,
            category: cat,
          );
        }).toList();
      }

      final goalStr = prefs.getString('mock_goals');
      if (goalStr != null) {
        final List dec = jsonDecode(goalStr);
        _goals = dec.map((e) => Goal.fromJson(e)).toList();
      }

      final notifStr = prefs.getString('mock_notifications');
      if (notifStr != null) {
        final List dec = jsonDecode(notifStr);
        _notifications = dec.map((e) => AppNotification.fromJson(e)).toList();
      }
    } catch (e) {
      debugPrint("SharedPreferences loading warning (reverting to memory presets): $e");
    }
  }

  // --- INTERFACE IMPLEMENTATIONS ---

  @override
  Future<bool> login(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 800));
    _currentUser = UserProfile(
      id: 'mock-user-123',
      name: email.split('@')[0].toUpperCase(),
      email: email,
      currencyPreference: 'USD',
      languagePreference: 'en',
      themePreference: 'dark',
      monthlyBudget: 2500.00,
      role: email.toLowerCase().contains('admin') ? 'admin' : 'user',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    _authController.add(_currentUser);
    await _saveToLocal();
    return true;
  }

  @override
  Future<bool> signInWithGoogle() async {
    return login('manish.google@gmail.com', 'google123');
  }

  @override
  Future<bool> register(String email, String password, String name, {String role = 'user'}) async {
    await Future.delayed(const Duration(milliseconds: 1000));
    _currentUser = UserProfile(
      id: _uuid.v4(),
      name: name,
      email: email,
      currencyPreference: 'USD',
      languagePreference: 'en',
      themePreference: 'dark',
      monthlyBudget: 3000.00,
      role: role,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    _authController.add(_currentUser);
    await _saveToLocal();
    return true;
  }

  @override
  Future<void> logout() async {
    await Future.delayed(const Duration(milliseconds: 300));
    _currentUser = null;
    _authController.add(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('mock_user');
  }

  @override
  Future<UserProfile> getUserProfile() async {
    if (_currentUser == null) throw Exception("Unauthorized session");
    return _currentUser!;
  }

  @override
  Future<UserProfile> updateProfile(UserProfile profile) async {
    _currentUser = profile;
    _authController.add(_currentUser);
    await _saveToLocal();
    return _currentUser!;
  }

  @override
  Future<List<Category>> getCategories() async {
    return _categories;
  }

  @override
  Future<Category> createCategory(Category category) async {
    final newCat = Category(
      id: _uuid.v4(),
      userId: _currentUser?.id,
      name: category.name,
      type: category.type,
      icon: category.icon,
      color: category.color,
    );
    _categories.add(newCat);
    await _saveToLocal();
    return newCat;
  }

  @override
  Future<List<Transaction>> getTransactions({String? type, String? categoryId, String? search}) async {
    List<Transaction> filtered = List.from(_transactions);
    
    if (type != null) {
      final targetType = type == 'income' ? TransactionType.income : TransactionType.expense;
      filtered = filtered.where((t) => t.type == targetType).toList();
    }
    
    if (categoryId != null) {
      filtered = filtered.where((t) => t.categoryId == categoryId).toList();
    }
    
    if (search != null && search.isNotEmpty) {
      filtered = filtered.where((t) =>
        (t.notes != null && t.notes!.toLowerCase().contains(search.toLowerCase())) ||
        (t.category != null && t.category!.name.toLowerCase().contains(search.toLowerCase()))
      ).toList();
    }
    
    // Sort transactions by date descending
    filtered.sort((a, b) => b.date.compareTo(a.date));
    return filtered;
  }

  @override
  Future<Transaction> createTransaction(Transaction transaction) async {
    final cat = _categories.firstWhere((c) => c.id == transaction.categoryId, orElse: () => _categories[0]);
    final newTxn = Transaction(
      id: _uuid.v4(),
      userId: _currentUser?.id ?? 'mock-user-123',
      categoryId: transaction.categoryId,
      amount: transaction.amount,
      type: transaction.type,
      date: transaction.date,
      notes: transaction.notes,
      paymentMethod: transaction.paymentMethod,
      attachmentUrl: transaction.attachmentUrl,
      isRecurring: transaction.isRecurring,
      recurrencePeriod: transaction.recurrencePeriod,
      category: cat,
    );
    
    _transactions.add(newTxn);
    
    // Check dynamic budget exceeding
    if (newTxn.type == TransactionType.expense) {
      _checkBudgetAlarms(newTxn);
    }
    
    await _saveToLocal();
    return newTxn;
  }

  @override
  Future<Transaction> updateTransaction(Transaction transaction) async {
    final index = _transactions.indexWhere((t) => t.id == transaction.id);
    if (index == -1) throw Exception("Transaction not found");
    
    final cat = _categories.firstWhere((c) => c.id == transaction.categoryId, orElse: () => _categories[0]);
    final updated = transaction.copyWith(category: cat);
    _transactions[index] = updated;
    
    await _saveToLocal();
    return updated;
  }

  @override
  Future<void> deleteTransaction(String id) async {
    _transactions.removeWhere((t) => t.id == id);
    await _saveToLocal();
  }

  @override
  Future<List<Budget>> getBudgets() async {
    return _budgets;
  }

  @override
  Future<Budget> setBudget(Budget budget) async {
    final cat = _categories.firstWhere((c) => c.id == budget.categoryId, orElse: () => _categories[0]);
    final existingIndex = _budgets.indexWhere((b) => b.categoryId == budget.categoryId);
    
    final newBudget = Budget(
      id: budget.id.isEmpty ? _uuid.v4() : budget.id,
      userId: _currentUser?.id ?? 'mock-user-123',
      categoryId: budget.categoryId,
      amount: budget.amount,
      period: budget.period,
      startDate: budget.startDate,
      endDate: budget.endDate,
      category: cat,
    );

    if (existingIndex != -1) {
      _budgets[existingIndex] = newBudget;
    } else {
      _budgets.add(newBudget);
    }
    
    await _saveToLocal();
    return newBudget;
  }

  @override
  Future<void> deleteBudget(String id) async {
    _budgets.removeWhere((b) => b.id == id);
    await _saveToLocal();
  }

  @override
  Future<List<Goal>> getGoals() async {
    return _goals;
  }

  @override
  Future<Goal> createGoal(Goal goal) async {
    final newGoal = Goal(
      id: _uuid.v4(),
      userId: _currentUser?.id ?? 'mock-user-123',
      name: goal.name,
      targetAmount: goal.targetAmount,
      currentAmount: goal.currentAmount,
      deadline: goal.deadline,
      status: 'active',
    );
    _goals.add(newGoal);
    await _saveToLocal();
    return newGoal;
  }

  @override
  Future<Goal> updateGoal(Goal goal) async {
    final index = _goals.indexWhere((g) => g.id == goal.id);
    if (index == -1) throw Exception("Goal not found");
    
    final updated = goal.copyWith();
    _goals[index] = updated;
    await _saveToLocal();
    return updated;
  }

  @override
  Future<void> deleteGoal(String id) async {
    _goals.removeWhere((g) => g.id == id);
    await _saveToLocal();
  }

  @override
  Future<List<AppNotification>> getNotifications() async {
    _notifications.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return _notifications;
  }

  @override
  Future<void> markNotificationRead(String id) async {
    final index = _notifications.indexWhere((n) => n.id == id);
    if (index != -1) {
      final n = _notifications[index];
      _notifications[index] = AppNotification(
        id: n.id,
        userId: n.userId,
        title: n.title,
        message: n.message,
        type: n.type,
        isRead: true,
        createdAt: n.createdAt,
      );
      await _saveToLocal();
    }
  }

  // --- DYNAMIC ALARM HELPER ---
  void _checkBudgetAlarms(Transaction newExpense) {
    final budget = _budgets.firstWhere(
      (b) => b.categoryId == newExpense.categoryId,
      orElse: () => Budget(id: '', userId: '', startDate: DateTime.now(), endDate: DateTime.now(), amount: 0),
    );
    
    if (budget.amount > 0) {
      // Calculate total spent in this category
      final totalSpent = _transactions
          .where((t) => t.categoryId == budget.categoryId && t.type == TransactionType.expense)
          .fold(0.0, (sum, item) => sum + item.amount);
      
      if (totalSpent >= budget.amount) {
        _addNotification(
          title: 'Budget Breached (${budget.category?.name ?? "Category"})',
          message: 'Alert! Your monthly expenses for ${budget.category?.name ?? "this category"} have exceeded your set limit of \$${budget.amount.toStringAsFixed(0)}.',
          type: 'budget_alert',
        );
      } else if (totalSpent >= budget.amount * 0.8) {
        _addNotification(
          title: 'Budget Alert (80% Reached)',
          message: 'Warning: You have used over 80% of your budget limit for ${budget.category?.name ?? "this category"}.',
          type: 'budget_alert',
        );
      }
    }
  }

  void _addNotification({required String title, required String message, required String type}) {
    final notif = AppNotification(
      id: _uuid.v4(),
      userId: _currentUser?.id ?? 'mock-user-123',
      title: title,
      message: message,
      type: type,
      isRead: false,
      createdAt: DateTime.now(),
    );
    _notifications.insert(0, notif);
  }

  // --- ADMIN PANEL API ENHANCEMENTS (MOCK) ---
  @override
  Future<List<UserProfile>> getAllProfiles() async {
    final now = DateTime.now();
    return [
      _currentUser ?? UserProfile(
        id: 'mock-user-123',
        name: 'User',
        email: 'user@finora.io',
        role: 'admin',
        createdAt: now,
        updatedAt: now,
      ),
      UserProfile(
        id: 'test-user-456',
        name: 'Jane Doe',
        email: 'jane@finora.io',
        role: 'user',
        createdAt: now.subtract(const Duration(days: 10)),
        updatedAt: now,
      ),
      UserProfile(
        id: 'test-user-789',
        name: 'Alex Johnson',
        email: 'alex@finora.io',
        role: 'user',
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now,
      ),
    ];
  }

  @override
  Future<UserProfile> updateUserRole(String id, String role) async {
    if (_currentUser != null && _currentUser!.id == id) {
      _currentUser = _currentUser!.copyWith(role: role);
      _authController.add(_currentUser);
      await _saveToLocal();
      return _currentUser!;
    }
    return UserProfile(
      id: id,
      name: 'Jane Doe',
      email: 'jane@finora.io',
      role: role,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<void> deleteUserAccount(String id) async {
    if (_currentUser != null && _currentUser!.id == id) {
      await logout();
    }
  }

  @override
  Future<List<Transaction>> getAllTransactions() async {
    return _transactions;
  }

  @override
  Future<void> deleteTransactionAdmin(String id) async {
    await deleteTransaction(id);
  }
}

class SupabaseFinanceRepository implements FinanceRepository {
  final _client = Supabase.instance.client;

  @override
  Future<String> uploadAvatar(String path) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception("Unauthorized session");
    
    final file = File(path);
    final fileBytes = await file.readAsBytes();
    final fileExt = path.split('.').last;
    final fileName = '${user.id}_${DateTime.now().millisecondsSinceEpoch}.$fileExt';
    
    try {
      await _client.storage.from('avatars').uploadBinary(
        fileName,
        fileBytes,
        fileOptions: FileOptions(
          contentType: 'image/$fileExt',
          upsert: true,
        ),
      );
    } catch (e) {
      try {
        await _client.storage.createBucket('avatars', const BucketOptions(public: true));
      } catch (_) {}
      
      await _client.storage.from('avatars').uploadBinary(
        fileName,
        fileBytes,
        fileOptions: FileOptions(
          contentType: 'image/$fileExt',
          upsert: true,
        ),
      );
    }
    
    return _client.storage.from('avatars').getPublicUrl(fileName);
  }

  @override
  UserProfile? get currentUser {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    return UserProfile(
      id: user.id,
      name: user.userMetadata?['name'] as String?,
      email: user.email ?? '',
      createdAt: DateTime.parse(user.createdAt),
      updatedAt: DateTime.now(),
    );
  }

  @override
  Stream<UserProfile?> get authStateChanges {
    return _client.auth.onAuthStateChange.map((state) {
      final user = state.session?.user;
      if (user == null) return null;
      return UserProfile(
        id: user.id,
        name: user.userMetadata?['name'] as String?,
        email: user.email ?? '',
        createdAt: DateTime.parse(user.createdAt),
        updatedAt: DateTime.now(),
      );
    });
  }

  @override
  Future<bool> login(String email, String password) async {
    final response = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    return response.user != null;
  }

  @override
  Future<bool> signInWithGoogle() async {
    return await _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: kIsWeb ? null : 'io.finora.app://login-callback',
    );
  }

  @override
  Future<bool> register(String email, String password, String name, {String role = 'user'}) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {
        'name': name,
        'role': role,
      },
    );
    return response.user != null;
  }

  @override
  Future<void> logout() async {
    await _client.auth.signOut();
  }

  @override
  Future<UserProfile> getUserProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception("User not authenticated");
    final data = await _client.from('profiles').select().eq('id', user.id).single();
    return UserProfile.fromJson(data);
  }

  @override
  Future<UserProfile> updateProfile(UserProfile profile) async {
    final data = await _client.from('profiles').update(profile.toJson()).eq('id', profile.id).select().single();
    return UserProfile.fromJson(data);
  }

  @override
  Future<List<Category>> getCategories() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return [];
    
    final data = await _client
        .from('categories')
        .select()
        .or('user_id.is.null,user_id.eq.$userId');
    var list = (data as List).map((e) => Category.fromJson(e)).toList();
    
    if (list.isEmpty) {
      // Automatic Provisioning fallback of default categories in case trigger missed it
      final defaults = [
        Category(id: '', userId: userId, name: 'Salary', type: TransactionType.income, icon: 'work', color: '#10B981'),
        Category(id: '', userId: userId, name: 'Freelance', type: TransactionType.income, icon: 'computer', color: '#3B82F6'),
        Category(id: '', userId: userId, name: 'Investments', type: TransactionType.income, icon: 'trending_up', color: '#8B5CF6'),
        Category(id: '', userId: userId, name: 'Food', type: TransactionType.expense, icon: 'restaurant', color: '#EF4444'),
        Category(id: '', userId: userId, name: 'Rent', type: TransactionType.expense, icon: 'home', color: '#F59E0B'),
        Category(id: '', userId: userId, name: 'Shopping', type: TransactionType.expense, icon: 'shopping_bag', color: '#EC4899'),
        Category(id: '', userId: userId, name: 'Travel', type: TransactionType.expense, icon: 'flight', color: '#06B6D4'),
        Category(id: '', userId: userId, name: 'Bills', type: TransactionType.expense, icon: 'receipt_long', color: '#64748B'),
        Category(id: '', userId: userId, name: 'Entertainment', type: TransactionType.expense, icon: 'sports_esports', color: '#8B5CF6'),
      ];
      for (var cat in defaults) {
        try {
          await createCategory(cat);
        } catch (_) {}
      }
      
      // Re-fetch after provisioning
      final freshData = await _client
          .from('categories')
          .select()
          .or('user_id.is.null,user_id.eq.$userId');
      list = (freshData as List).map((e) => Category.fromJson(e)).toList();
    }
    return list;
  }

  @override
  Future<Category> createCategory(Category category) async {
    final data = await _client.from('categories').insert(category.toJson()).select().single();
    return Category.fromJson(data);
  }

  @override
  Future<List<Transaction>> getTransactions({String? type, String? categoryId, String? search}) async {
    var query = _client.from('transactions').select('*, category:categories(*)');
    
    if (type != null) {
      query = query.eq('type', type);
    }
    if (categoryId != null) {
      query = query.eq('category_id', categoryId);
    }
    if (search != null && search.isNotEmpty) {
      query = query.ilike('notes', '%$search%');
    }
    
    final data = await query.order('date', ascending: false);
    return (data as List).map((e) => Transaction.fromJson(e)).toList();
  }

  @override
  Future<Transaction> createTransaction(Transaction transaction) async {
    final data = await _client.from('transactions').insert(transaction.toJson()).select('*, category:categories(*)').single();
    return Transaction.fromJson(data);
  }

  @override
  Future<Transaction> updateTransaction(Transaction transaction) async {
    final data = await _client.from('transactions').update(transaction.toJson()).eq('id', transaction.id).select('*, category:categories(*)').single();
    return Transaction.fromJson(data);
  }

  @override
  Future<void> deleteTransaction(String id) async {
    await _client.from('transactions').delete().eq('id', id);
  }

  @override
  Future<List<Budget>> getBudgets() async {
    final data = await _client.from('budgets').select('*, category:categories(*)');
    return (data as List).map((e) => Budget.fromJson(e)).toList();
  }

  @override
  Future<Budget> setBudget(Budget budget) async {
    final data = await _client.from('budgets').upsert(budget.toJson()).select('*, category:categories(*)').single();
    return Budget.fromJson(data);
  }

  @override
  Future<void> deleteBudget(String id) async {
    await _client.from('budgets').delete().eq('id', id);
  }

  @override
  Future<List<Goal>> getGoals() async {
    final data = await _client.from('goals').select();
    return (data as List).map((e) => Goal.fromJson(e)).toList();
  }

  @override
  Future<Goal> createGoal(Goal goal) async {
    final data = await _client.from('goals').insert(goal.toJson()).select().single();
    return Goal.fromJson(data);
  }

  @override
  Future<Goal> updateGoal(Goal goal) async {
    final data = await _client.from('goals').update(goal.toJson()).eq('id', goal.id).select().single();
    return Goal.fromJson(data);
  }

  @override
  Future<void> deleteGoal(String id) async {
    await _client.from('goals').delete().eq('id', id);
  }

  @override
  Future<List<AppNotification>> getNotifications() async {
    final data = await _client.from('notifications').select().order('created_at', ascending: false);
    return (data as List).map((e) => AppNotification.fromJson(e)).toList();
  }

  @override
  Future<void> markNotificationRead(String id) async {
    await _client.from('notifications').update({'is_read': true}).eq('id', id);
  }

  // --- ADMIN PANEL API ENHANCEMENTS (SUPABASE) ---
  @override
  Future<List<UserProfile>> getAllProfiles() async {
    final data = await _client.from('profiles').select().order('created_at', ascending: false);
    return (data as List).map((e) => UserProfile.fromJson(e)).toList();
  }

  @override
  Future<UserProfile> updateUserRole(String id, String role) async {
    final data = await _client.from('profiles').update({'role': role}).eq('id', id).select().single();
    return UserProfile.fromJson(data);
  }

  @override
  Future<void> deleteUserAccount(String id) async {
    // Delete from public.profiles table, cascading constraints will clean up related data
    await _client.from('profiles').delete().eq('id', id);
  }

  @override
  Future<List<Transaction>> getAllTransactions() async {
    final data = await _client.from('transactions').select('*, category:categories(*)').order('date', ascending: false);
    return (data as List).map((e) => Transaction.fromJson(e)).toList();
  }

  @override
  Future<void> deleteTransactionAdmin(String id) async {
    await _client.from('transactions').delete().eq('id', id);
  }
}
