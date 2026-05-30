import 'package:uuid/uuid.dart';

enum TransactionType { income, expense }

class UserProfile {
  final String id;
  final String? name;
  final String email;
  final String? phone;
  final String? avatarUrl;
  final String currencyPreference;
  final String languagePreference;
  final String themePreference;
  final double monthlyBudget;
  final String role;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserProfile({
    required this.id,
    this.name,
    required this.email,
    this.phone,
    this.avatarUrl,
    this.currencyPreference = 'USD',
    this.languagePreference = 'en',
    this.themePreference = 'dark',
    this.monthlyBudget = 0.0,
    this.role = 'user',
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      name: json['name'] as String?,
      email: json['email'] as String,
      phone: json['phone'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      currencyPreference: json['currency_preference'] as String? ?? 'USD',
      languagePreference: json['language_preference'] as String? ?? 'en',
      themePreference: json['theme_preference'] as String? ?? 'dark',
      monthlyBudget: (json['monthly_budget'] as num?)?.toDouble() ?? 0.0,
      role: json['role'] as String? ?? 'user',
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'avatar_url': avatarUrl,
      'currency_preference': currencyPreference,
      'language_preference': languagePreference,
      'theme_preference': themePreference,
      'monthly_budget': monthlyBudget,
      'role': role,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  UserProfile copyWith({
    String? name,
    String? phone,
    String? avatarUrl,
    String? currencyPreference,
    String? languagePreference,
    String? themePreference,
    double? monthlyBudget,
    String? role,
  }) {
    return UserProfile(
      id: id,
      name: name ?? this.name,
      email: email,
      phone: phone ?? this.phone,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      currencyPreference: currencyPreference ?? this.currencyPreference,
      languagePreference: languagePreference ?? this.languagePreference,
      themePreference: themePreference ?? this.themePreference,
      monthlyBudget: monthlyBudget ?? this.monthlyBudget,
      role: role ?? this.role,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}

class Category {
  final String id;
  final String? userId; // NULL means system default
  final String name;
  final TransactionType type;
  final String icon; // Icon name identifier
  final String color; // Hex color code string

  Category({
    required this.id,
    this.userId,
    required this.name,
    required this.type,
    required this.icon,
    required this.color,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id'] as String,
      userId: json['user_id'] as String?,
      name: json['name'] as String,
      type: json['type'] == 'income' ? TransactionType.income : TransactionType.expense,
      icon: json['icon'] as String? ?? 'help',
      color: json['color'] as String? ?? '#64748B',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id.isEmpty ? const Uuid().v4() : id,
      'user_id': userId,
      'name': name,
      'type': type == TransactionType.income ? 'income' : 'expense',
      'icon': icon,
      'color': color,
    };
  }
}

class Transaction {
  final String id;
  final String userId;
  final String? categoryId;
  final double amount;
  final TransactionType type;
  final DateTime date;
  final String? notes;
  final String paymentMethod;
  final String? attachmentUrl;
  final bool isRecurring;
  final String recurrencePeriod; // 'none', 'daily', 'weekly', 'monthly', 'yearly'
  
  // Custom joined field
  final Category? category;

  Transaction({
    required this.id,
    required this.userId,
    this.categoryId,
    required this.amount,
    required this.type,
    required this.date,
    this.notes,
    this.paymentMethod = 'Cash',
    this.attachmentUrl,
    this.isRecurring = false,
    this.recurrencePeriod = 'none',
    this.category,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      categoryId: json['category_id'] as String?,
      amount: (json['amount'] as num).toDouble(),
      type: json['type'] == 'income' ? TransactionType.income : TransactionType.expense,
      date: DateTime.parse(json['date'] as String),
      notes: json['notes'] as String?,
      paymentMethod: json['payment_method'] as String? ?? 'Cash',
      attachmentUrl: json['attachment_url'] as String?,
      isRecurring: json['is_recurring'] as bool? ?? false,
      recurrencePeriod: json['recurrence_period'] as String? ?? 'none',
      category: json['category'] != null ? Category.fromJson(json['category'] as Map<String, dynamic>) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id.isEmpty ? const Uuid().v4() : id,
      'user_id': userId,
      'category_id': categoryId,
      'amount': amount,
      'type': type == TransactionType.income ? 'income' : 'expense',
      'date': date.toIso8601String(),
      'notes': notes,
      'payment_method': paymentMethod,
      'attachment_url': attachmentUrl,
      'is_recurring': isRecurring,
      'recurrence_period': recurrencePeriod,
    };
  }

  Transaction copyWith({
    String? categoryId,
    double? amount,
    TransactionType? type,
    DateTime? date,
    String? notes,
    String? paymentMethod,
    String? attachmentUrl,
    bool? isRecurring,
    String? recurrencePeriod,
    Category? category,
  }) {
    return Transaction(
      id: id,
      userId: userId,
      categoryId: categoryId ?? this.categoryId,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      date: date ?? this.date,
      notes: notes ?? this.notes,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      attachmentUrl: attachmentUrl ?? this.attachmentUrl,
      isRecurring: isRecurring ?? this.isRecurring,
      recurrencePeriod: recurrencePeriod ?? this.recurrencePeriod,
      category: category ?? this.category,
    );
  }
}

class Budget {
  final String id;
  final String userId;
  final String? categoryId; // NULL means overall budget
  final double amount;
  final String period; // 'weekly', 'monthly', 'yearly'
  final DateTime startDate;
  final DateTime endDate;

  // Joined category
  final Category? category;

  Budget({
    required this.id,
    required this.userId,
    this.categoryId,
    required this.amount,
    this.period = 'monthly',
    required this.startDate,
    required this.endDate,
    this.category,
  });

  factory Budget.fromJson(Map<String, dynamic> json) {
    return Budget(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      categoryId: json['category_id'] as String?,
      amount: (json['amount'] as num).toDouble(),
      period: json['period'] as String? ?? 'monthly',
      startDate: DateTime.parse(json['start_date'] as String),
      endDate: DateTime.parse(json['end_date'] as String),
      category: json['category'] != null ? Category.fromJson(json['category'] as Map<String, dynamic>) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id.isEmpty ? const Uuid().v4() : id,
      'user_id': userId,
      'category_id': categoryId,
      'amount': amount,
      'period': period,
      'start_date': startDate.toIso8601String().split('T')[0],
      'end_date': endDate.toIso8601String().split('T')[0],
    };
  }
}

class Goal {
  final String id;
  final String userId;
  final String name;
  final double targetAmount;
  final double currentAmount;
  final DateTime deadline;
  final String status; // 'active', 'achieved', 'paused'

  Goal({
    required this.id,
    required this.userId,
    required this.name,
    required this.targetAmount,
    this.currentAmount = 0.0,
    required this.deadline,
    this.status = 'active',
  });

  factory Goal.fromJson(Map<String, dynamic> json) {
    return Goal(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      name: json['name'] as String,
      targetAmount: (json['target_amount'] as num).toDouble(),
      currentAmount: (json['current_amount'] as num?)?.toDouble() ?? 0.0,
      deadline: DateTime.parse(json['deadline'] as String),
      status: json['status'] as String? ?? 'active',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id.isEmpty ? const Uuid().v4() : id,
      'user_id': userId,
      'name': name,
      'target_amount': targetAmount,
      'current_amount': currentAmount,
      'deadline': deadline.toIso8601String().split('T')[0],
      'status': status,
    };
  }

  Goal copyWith({
    String? name,
    double? targetAmount,
    double? currentAmount,
    DateTime? deadline,
    String? status,
  }) {
    return Goal(
      id: id,
      userId: userId,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      deadline: deadline ?? this.deadline,
      status: status ?? this.status,
    );
  }
}

class AppNotification {
  final String id;
  final String userId;
  final String title;
  final String message;
  final String type; // 'budget_alert', 'goal_reminder', etc.
  final bool isRead;
  final DateTime createdAt;

  AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.type,
    this.isRead = false,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      title: json['title'] as String,
      message: json['message'] as String,
      type: json['type'] as String,
      isRead: json['is_read'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id.isEmpty ? const Uuid().v4() : id,
      'user_id': userId,
      'title': title,
      'message': message,
      'type': type,
      'is_read': isRead,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
