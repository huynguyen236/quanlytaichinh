import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/group.dart';
import '../models/split_bill.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';
import '../utils/avatar_icons.dart';
import '../utils/formatters.dart';
import '../widgets/add_settlement_sheet.dart';
import '../widgets/add_split_sheet.dart';
import '../widgets/empty_state.dart';
import 'who_pays_wheel_screen.dart';

/// Màn "Chia tiền" (Splitwise) của một nhóm: tổng quan dư nợ, số dư từng
/// người, và danh sách các khoản chia.
class SplitBillScreen extends ConsumerWidget {
  const SplitBillScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(groupRepositoryProvider);
    final group = repo.currentGroup;
    if (group == null) {
      return const Scaffold(body: Center(child: Text('Không tìm thấy nhóm')));
    }

    final myId = ref.read(authRepositoryProvider).currentUser?.id ?? '';
    final iAmAdmin = repo.isAdmin(myId);
    final net = group.splitNetByUser;
    final myNet = net[myId] ?? 0;
    final scheme = Theme.of(context).colorScheme;

    // "Ai nợ ai": admin xem toàn bộ tổng hợp; member/thủ quỹ chỉ xem các
    // dòng liên quan đến mình (mình nợ ai / ai nợ mình).
    final owes = iAmAdmin
        ? group.whoOwesWhom
        : group.whoOwesWhom
            .where((t) => t.from == myId || t.to == myId)
            .toList();

    final splits = [...group.splits]..sort((a, b) => b.date.compareTo(a.date));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chia tiền'),
        actions: [
          // Mọi thành viên đều dùng được các tính năng chia tiền.
          IconButton(
            tooltip: 'Ai trả tiền?',
            icon: const Icon(Icons.casino),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const WhoPaysWheelScreen()),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAddSplitSheet(context),
        icon: const Icon(Icons.add),
        label: const Text('Khoản chia'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _MyBalanceCard(net: myNet),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Số dư từng người',
                  style: Theme.of(context).textTheme.titleMedium),
              TextButton.icon(
                onPressed: () => showAddSettlementSheet(context),
                icon: const Icon(Icons.handshake, size: 18),
                label: const Text('Trả nợ'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          for (final m in group.members)
            _BalanceTile(
              name: m.name,
              userId: m.userId,
              net: net[m.userId] ?? 0,
            ),
          const SizedBox(height: 16),
          Text(iAmAdmin ? 'Ai nợ ai' : 'Nợ liên quan đến bạn',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          if (owes.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                iAmAdmin
                    ? 'Mọi người đã cân bằng 🎉'
                    : 'Bạn không nợ ai, cũng không ai nợ bạn 🎉',
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            )
          else
            for (final t in owes)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: Icon(Icons.arrow_forward, color: scheme.expense),
                title: Text(
                    '${_displayName(group, t.from, myId)}  →  ${_displayName(group, t.to, myId)}'),
                subtitle: Text('nợ ${formatMoney(t.amount)}',
                    style: TextStyle(color: scheme.expense)),
                trailing: TextButton(
                  onPressed: () => showAddSettlementSheet(
                    context,
                    initialFrom: t.from,
                    initialTo: t.to,
                    initialAmount: t.amount,
                  ),
                  child: Text('Trả cho ${_displayName(group, t.to, myId)}'),
                ),
              ),
          const SizedBox(height: 16),
          Text('Các khoản chia',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          if (splits.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: const EmptyState(
                icon: Icons.call_split,
                message: 'Chưa có khoản chia nào.\nNhấn + để thêm.',
              ),
            )
          else
            for (final b in splits)
              _SplitTile(
                bill: b,
                group: group,
                canDelete: iAmAdmin,
                onDelete: () => _confirmDelete(context, ref, b),
              ),
          const SizedBox(height: 80), // chừa chỗ FAB
        ],
      ),
    );
  }


  /// Tên hiển thị theo userId; trả 'Bạn' nếu là chính người đang xem
  /// ([meId]), '—' nếu không tìm thấy.
  String _displayName(FundGroup group, String userId, String meId) {
    if (userId == meId) return 'Bạn';
    for (final m in group.members) {
      if (m.userId == userId) return m.name;
    }
    return '—';
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, SplitBill bill) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Xoá khoản chia?'),
        content: Text('"${bill.title}" sẽ bị xoá khỏi nhóm.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Xoá'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(groupRepositoryProvider).deleteSplit(bill.id);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }
}

/// Thẻ tóm tắt dư nợ của chính người dùng.
class _MyBalanceCard extends StatelessWidget {
  const _MyBalanceCard({required this.net});

  final int net;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (String label, Color color, IconData icon) = switch (net) {
      > 0 => ('Bạn được nhận', scheme.income, Icons.trending_up),
      < 0 => ('Bạn đang nợ', scheme.expense, Icons.trending_down),
      _ => ('Bạn đã cân bằng', scheme.onSurfaceVariant, Icons.check_circle),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: color.withValues(alpha: 0.15),
              foregroundColor: color,
              child: Icon(icon),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 2),
                Text(
                  formatMoney(net.abs()),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Dòng số dư ròng của một thành viên (được nhận / nợ / cân bằng).
class _BalanceTile extends StatelessWidget {
  const _BalanceTile({
    required this.name,
    required this.userId,
    required this.net,
  });

  final String name;
  final String userId;
  final int net;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = colorForKey(userId);
    final (String text, Color amountColor) = switch (net) {
      > 0 => ('được nhận ${formatMoney(net)}', scheme.income),
      < 0 => ('nợ ${formatMoney(-net)}', scheme.expense),
      _ => ('đã cân bằng', scheme.onSurfaceVariant),
    };
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.15),
        foregroundColor: color,
        child: Icon(iconForMember(userId), size: 22),
      ),
      title: Text(name),
      subtitle: Text(text, style: TextStyle(color: amountColor)),
    );
  }
}

/// Một khoản chia: tiêu đề, người trả, tổng tiền, ngày; mở rộng xem chi tiết.
class _SplitTile extends StatelessWidget {
  const _SplitTile({
    required this.bill,
    required this.group,
    required this.canDelete,
    required this.onDelete,
  });

  final SplitBill bill;
  final FundGroup group;
  final bool canDelete;
  final VoidCallback onDelete;

  String _name(String userId) {
    for (final m in group.members) {
      if (m.userId == userId) return m.name;
    }
    return '—';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        shape: const Border(),
        leading: CircleAvatar(
          backgroundColor: scheme.primary.withValues(alpha: 0.12),
          foregroundColor: scheme.primary,
          child: const Icon(Icons.receipt_long, size: 20),
        ),
        title: Text(bill.title),
        subtitle: Text(
          '${_name(bill.payerUserId)} trả · ${formatDate(bill.date)}',
        ),
        trailing: Text(
          formatMoney(bill.totalAmount),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        children: [
          for (final s in bill.shares)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_name(s.userId)),
                  Text(formatMoney(s.amount)),
                ],
              ),
            ),
          if (bill.note != null && bill.note!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Ghi chú: ${bill.note}',
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ),
          ],
          if (canDelete)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onDelete,
                icon: Icon(Icons.delete_outline, color: scheme.error, size: 18),
                label: Text('Xoá', style: TextStyle(color: scheme.error)),
              ),
            ),
        ],
      ),
    );
  }
}
