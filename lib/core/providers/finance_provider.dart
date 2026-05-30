import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/financial_models.dart';
import '../services/finance_repository.dart';

// Set this flag to true to connect to your live Supabase database!
// Make sure to also provide your Supabase URL and Key credentials in main.dart!
const bool useSupabase = true;

// 1. Finance Repository Provider
final financeRepositoryProvider = Provider<FinanceRepository>((ref) {
  if (useSupabase) {
    return SupabaseFinanceRepository();
  }
  // Returns MockFinanceRepository by default, preserving full persistent sandbox mechanics
  return MockFinanceRepository();
});

// 2. Auth State Provider (tracks current user session stream)
final authStateProvider = StreamProvider<UserProfile?>((ref) {
  final repository = ref.watch(financeRepositoryProvider);
  return repository.authStateChanges.asyncMap((user) async {
    if (user == null) return null;
    try {
      // Load rich database UserProfile containing dynamic user roles
      return await repository.getUserProfile();
    } catch (e) {
      debugPrint("DB Profile Load Warning (using auth session fallback): $e");
      return user; // Return session user fallback if profiles table hasn't synced yet
    }
  }).transform(
    StreamTransformer<UserProfile?, UserProfile?>.fromHandlers(
      handleData: (data, sink) {
        sink.add(data);
      },
      handleError: (error, stackTrace, sink) {
        debugPrint("Auth Session Recovery Error (gracefully handled): $error");
        // Emits null instead of propagating the error to the widget tree
        sink.add(null);
      },
    ),
  );
});

// 3. User Preferences & Theme State Management
class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier() : super(ThemeMode.dark) {
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isDark = prefs.getBool('is_dark_theme') ?? true;
      state = isDark ? ThemeMode.dark : ThemeMode.light;
    } catch (_) {}
  }

  Future<void> toggleTheme() async {
    state = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('is_dark_theme', state == ThemeMode.dark);
    } catch (_) {}
  }
}

final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier();
});

// 4. Global Currency Settings Provider
class CurrencyNotifier extends StateNotifier<String> {
  CurrencyNotifier() : super('\$') {
    _loadCurrency();
  }

  Future<void> _loadCurrency() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      state = prefs.getString('app_currency_symbol') ?? '\$';
    } catch (_) {}
  }

  Future<void> setCurrency(String symbol) async {
    state = symbol;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('app_currency_symbol', symbol);
    } catch (_) {}
  }
}

final currencyProvider = StateNotifierProvider<CurrencyNotifier, String>((ref) {
  return CurrencyNotifier();
});

// 5. Global Data Refresh Trigger
// A simple integer increment provider used to trigger recalculations/re-fetches of lists
class RefreshNotifier extends StateNotifier<int> {
  RefreshNotifier() : super(0);
  void triggerRefresh() => state = state + 1;
}

final dataRefreshProvider = StateNotifierProvider<RefreshNotifier, int>((ref) {
  return RefreshNotifier();
});

// 6. Reactive Notifications Provider
final notificationsProvider = FutureProvider<List<AppNotification>>((ref) async {
  ref.watch(dataRefreshProvider);
  final repo = ref.watch(financeRepositoryProvider);
  try {
    return await repo.getNotifications();
  } catch (e) {
    return [];
  }
});
