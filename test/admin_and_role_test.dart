import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:finora/core/models/financial_models.dart';
import 'package:finora/core/services/finance_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('UserProfile Model Role-Based Tests', () {
    test('JSON serialization contains default user role', () {
      final now = DateTime.now();
      final user = UserProfile(
        id: 'user-123',
        email: 'test@finora.io',
        createdAt: now,
        updatedAt: now,
      );

      expect(user.role, equals('user'));

      final json = user.toJson();
      expect(json['role'], equals('user'));

      final fromJson = UserProfile.fromJson(json);
      expect(fromJson.role, equals('user'));
    });

    test('JSON serialization handles custom admin role', () {
      final now = DateTime.now();
      final admin = UserProfile(
        id: 'admin-123',
        email: 'admin@finora.io',
        role: 'admin',
        createdAt: now,
        updatedAt: now,
      );

      expect(admin.role, equals('admin'));

      final json = admin.toJson();
      expect(json['role'], equals('admin'));

      final fromJson = UserProfile.fromJson(json);
      expect(fromJson.role, equals('admin'));
    });

    test('copyWith updates the role field correctly', () {
      final now = DateTime.now();
      final user = UserProfile(
        id: 'user-123',
        email: 'test@finora.io',
        createdAt: now,
        updatedAt: now,
      );

      final updatedUser = user.copyWith(role: 'admin');
      expect(updatedUser.role, equals('admin'));
      expect(updatedUser.email, equals('test@finora.io'));
    });
  });

  group('MockFinanceRepository Admin API Tests', () {
    late MockFinanceRepository repo;

    setUp(() {
      repo = MockFinanceRepository();
    });

    test('getAllProfiles returns profiles, and updating role works', () async {
      final profiles = await repo.getAllProfiles();
      expect(profiles.length, greaterThanOrEqualTo(2));
      
      // By default the current user has 'user' role
      final currentUserProfile = profiles.firstWhere((p) => p.id == 'mock-user-123');
      expect(currentUserProfile.role, equals('user'));

      // Update the current user role to admin
      final updatedProfile = await repo.updateUserRole('mock-user-123', 'admin');
      expect(updatedProfile.role, equals('admin'));
      expect(repo.currentUser?.role, equals('admin'));

      // Verify that getAllProfiles now reflects the updated admin role
      final newProfiles = await repo.getAllProfiles();
      final updatedInList = newProfiles.firstWhere((p) => p.id == 'mock-user-123');
      expect(updatedInList.role, equals('admin'));
    });

    test('getAllTransactions returns all global transactions for ledger auditing', () async {
      final transactions = await repo.getAllTransactions();
      expect(transactions, isNotEmpty);
      expect(transactions.any((t) => t.id == 't1'), isTrue);
      expect(transactions.any((t) => t.amount == 5000.00), isTrue);
    });

    test('deleteTransactionAdmin deletes transactions from ledger override', () async {
      final originalTransactions = await repo.getAllTransactions();
      final int originalCount = originalTransactions.length;

      await repo.deleteTransactionAdmin('t1');

      final updatedTransactions = await repo.getTransactions();
      expect(updatedTransactions.length, equals(originalCount - 1));
      expect(updatedTransactions.any((t) => t.id == 't1'), isFalse);
    });

    test('deleteUserAccount triggers logout when current user deletes themselves', () async {
      expect(repo.currentUser, isNotNull);
      final currentUserId = repo.currentUser!.id;

      await repo.deleteUserAccount(currentUserId);

      expect(repo.currentUser, isNull);
    });
  });
}

