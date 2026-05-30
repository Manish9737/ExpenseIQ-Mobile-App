import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:finora/main.dart';
import 'package:finora/core/providers/finance_provider.dart';
import 'package:finora/core/services/finance_repository.dart';

void main() {
  testWidgets('App compiles and mounts smoke test', (WidgetTester tester) async {
    // Build our app under ProviderScope overriding Supabase with Mock for robust isolated testing
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          financeRepositoryProvider.overrideWithValue(MockFinanceRepository()),
        ],
        child: const ExpenseIQApp(),
      ),
    );

    // Verify that the ExpenseIQApp mounts successfully in the widget tree
    expect(find.byType(ExpenseIQApp), findsOneWidget);
  });
}
