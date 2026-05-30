import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/providers/finance_provider.dart';
import '../../../core/models/financial_models.dart';

class NotificationBellSheet extends ConsumerWidget {
  const NotificationBellSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(dataRefreshProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final notificationsAsync = ref.watch(notificationsProvider);
    final notifs = notificationsAsync.valueOrNull ?? [];

    return GlassCard(
      blur: 20,
      opacity: 0.16,
      borderRadius: 30,
      padding: const EdgeInsets.only(top: 16, left: 24, right: 24, bottom: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Bottom Sheet handle indicator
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
          
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Notifications',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (notifs.any((n) => !n.isRead))
                TextButton(
                  onPressed: () async {
                    final repo = ref.read(financeRepositoryProvider);
                    for (var n in notifs) {
                      if (!n.isRead) {
                        await repo.markNotificationRead(n.id);
                      }
                    }
                    ref.read(dataRefreshProvider.notifier).triggerRefresh();
                  },
                  child: const Text('Mark all read', style: TextStyle(color: AppColors.primary)),
                ),
            ],
          ),
          const SizedBox(height: 16),
          
          if (notifs.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text('You are all caught up!', style: TextStyle(color: Colors.grey)),
              ),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: notifs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final n = notifs[index];
                  
                  return InkWell(
                    onTap: () async {
                      if (!n.isRead) {
                        await ref.read(financeRepositoryProvider).markNotificationRead(n.id);
                        ref.read(dataRefreshProvider.notifier).triggerRefresh();
                      }
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: n.isRead
                            ? Colors.transparent
                            : AppColors.primary.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: n.isRead
                              ? (isDark ? Colors.white10 : Colors.black12)
                              : AppColors.primary.withOpacity(0.2),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: n.type == 'budget_alert'
                                  ? AppColors.expense.withOpacity(0.1)
                                  : AppColors.accent.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              n.type == 'budget_alert'
                                  ? Icons.warning_amber_rounded
                                  : Icons.emoji_events_outlined,
                              color: n.type == 'budget_alert'
                                  ? AppColors.expense
                                  : AppColors.accent,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  n.title,
                                  style: TextStyle(
                                    fontWeight: n.isRead ? FontWeight.w600 : FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  n.message,
                                  style: const TextStyle(fontSize: 12, color: Colors.grey, height: 1.4),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
