import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/group.dart';
import '../models/split_bill.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';
import '../utils/avatar_icons.dart';
import '../utils/formatters.dart';
import '../utils/reminders.dart';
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

    final splits = [...group.splits]..sort((a, b) => b.date.compareTo(a.date));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chia tiền'),
        actions: [
          // Chỉ admin mới dùng được các tính năng chia tiền.
          if (iAmAdmin)
            IconButton(
              tooltip: 'Ai trả tiền?',
              icon: const Icon(Icons.casino),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const WhoPaysWheelScreen()),
              ),
            ),
        ],
      ),
      floatingActionButton: iAmAdmin
          ? FloatingActionButton.extended(
              onPressed: () => showAddSplitSheet(context),
              icon: const Icon(Icons.add),
              label: const Text('Khoản chia'),
            )
          : null,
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
              if (iAmAdmin)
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
              onPay: (iAmAdmin && (net[m.userId] ?? 0) < 0)
                  ? () => showAddSettlementSheet(
                        context,
                        initialFrom: m.userId,
                        initialAmount: -(net[m.userId] ?? 0),
                      )
                  : null,
              onRemind: (iAmAdmin && (net[m.userId] ?? 0) < 0)
                  ? () => _remind(context, group, m.name, -(net[m.userId] ?? 0))
                  : null,
            ),
          const SizedBox(height: 16),
          Text('Các khoản chia',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          if (splits.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: EmptyState(
                icon: Icons.call_split,
                message: iAmAdmin
                    ? 'Chưa có khoản chia nào.\nNhấn + để thêm.'
                    : 'Chưa có khoản chia nào.',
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

  Future<void> _remind(
      BuildContext context, FundGroup group, String name, int amount) async {
    final msg = debtReminderMessage(
      name: name,
      amount: amount,
      groupName: group.name,
    );
    await Clipboard.setData(ClipboardData(text: msg));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã copy lời nhắc')),
    );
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

/// Dòng số dư của một thành viên + nút "Trả" nếu họ đang nợ.
class _BalanceTile extends StatelessWidget {
  const _BalanceTile({
    required this.name,
    required this.userId,
    required this.net,
    this.onPay,
    this.onRemind,
  });

  final String name;
  final String userId;
  final int net;
  final VoidCallback? onPay;
  final VoidCallback? onRemind;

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
      trailing: (onPay == null && onRemind == null)
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (onRemind != null)
                  IconButton(
                    tooltip: 'Nhắc trả nợ',
                    icon: const Icon(Icons.notifications_none),
                    onPressed: onRemind,
                  ),
                if (onPay != null)
                  TextButton(onPressed: onPay, child: const Text('Trả')),
              ],
            ),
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
