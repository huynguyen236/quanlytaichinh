import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/transaction.dart';
import '../providers/app_providers.dart';
import '../widgets/add_transaction_sheet.dart';
import '../widgets/balance_card.dart';
import '../widgets/empty_state.dart';
import '../widgets/member_tile.dart';

class FundScreen extends ConsumerWidget {
  const FundScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final group = ref.watch(groupRepositoryProvider);
    final auth = ref.watch(authRepositoryProvider);

    if (!group.hasGroup) {
      return Scaffold(
        appBar: AppBar(title: const Text('Quỹ nhóm')),
        body: const EmptyState(
          icon: Icons.savings_outlined,
          message: 'Chưa có nhóm. Hãy tạo hoặc tham gia một nhóm từ Trang chủ.',
        ),
      );
    }

    final current = group.currentGroup!;
    // Chỉ admin mới được chi tiền
    final iAmAdmin = group.isAdmin(auth.currentUser?.id ?? '');

    return Scaffold(
      appBar: AppBar(title: const Text('Quỹ nhóm')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          BalanceCard(balance: current.balance, groupName: current.name),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () =>
                      showAddTransactionSheet(context, initialType: TxType.income),
                  icon: const Icon(Icons.south_west),
                  label: const Text('Thu'),
                ),
              ),
              // Nút "Chi" chỉ hiện với admin
              if (iAmAdmin) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () =>
                        showAddTransactionSheet(context, initialType: TxType.expense),
                    icon: const Icon(Icons.north_east),
                    label: const Text('Chi'),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton.icon(
                onPressed: () => context.push('/group/${current.id}/detail'),
                icon: const Icon(Icons.list_alt),
                label: const Text('Xem chi tiết'),
              ),
              TextButton.icon(
                onPressed: () => context.push('/group/${current.id}/report'),
                icon: const Icon(Icons.pie_chart_outline),
                label: const Text('Xem báo cáo'),
              ),
            ],
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text('Đóng góp của thành viên',
                style: Theme.of(context).textTheme.titleMedium),
          ),
          for (final m in current.members)
            MemberTile(member: m, showContribution: true),
        ],
      ),
    );
  }
}
