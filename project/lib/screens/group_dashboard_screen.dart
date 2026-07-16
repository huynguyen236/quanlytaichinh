import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/group.dart';
import '../models/transaction.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';
import '../widgets/add_transaction_sheet.dart';
import '../widgets/balance_card.dart';
import '../widgets/contribution_reminder_card.dart';
import '../widgets/debt_reminder_banner.dart';
import '../widgets/empty_state.dart';
import '../widgets/goal_card.dart';
import '../widgets/stat_card.dart';
import '../widgets/transaction_tile.dart';

/// Màn dashboard của một nhóm cụ thể.
/// Được push từ HomeScreen sau khi chọn nhóm.
class GroupDashboardScreen extends ConsumerWidget {
  const GroupDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final group = ref.watch(groupRepositoryProvider);
    final current = group.currentGroup;

    if (current == null) {
      return const Scaffold(body: Center(child: Text('Không tìm thấy nhóm')));
    }

    final scheme = Theme.of(context).colorScheme;
    final recent = [...current.transactions]
      ..sort((a, b) => b.date.compareTo(a.date));
    final recentTop = recent.take(8).toList();

    return Scaffold(
      appBar: AppBar(title: Text(current.name)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAddTransactionSheet(context),
        icon: const Icon(Icons.add),
        label: const Text('Thu / Chi'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DebtReminderBanner(group: current),
          BalanceCard(balance: current.balance),
          const SizedBox(height: 12),
          GoalCard(group: current),
          const SizedBox(height: 12),
          ContributionReminderCard(group: current),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  label: 'Tổng thu',
                  amount: current.totalIncome,
                  icon: Icons.south_west,
                  color: scheme.income,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  label: 'Tổng chi',
                  amount: current.totalExpense,
                  icon: Icons.north_east,
                  color: scheme.expense,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Giao dịch gần đây',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          if (recentTop.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: EmptyState(
                icon: Icons.receipt_long,
                message: 'Chưa có giao dịch nào.\nNhấn + để thêm.',
              ),
            )
          else
            for (final t in recentTop)
              TransactionTile(tx: t, byName: _name(current, t)),
          const SizedBox(height: 80), // chừa chỗ FAB
        ],
      ),
    );
  }

  String _name(FundGroup g, GroupTransaction t) {
    for (final m in g.members) {
      if (m.userId == t.byUserId) return m.name;
    }
    return '—';
  }
}
