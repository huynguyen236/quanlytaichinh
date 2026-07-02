import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/group.dart';
import '../providers/app_providers.dart';
import '../utils/formatters.dart';

/// Thẻ "Mục tiêu quỹ" hiển thị trên dashboard của nhóm.
///
/// - Đã đặt mục tiêu: hiện tên + thanh tiến độ + số dư/đích + phần còn thiếu.
///   Admin thấy thêm menu Sửa / Xoá.
/// - Chưa đặt & là admin: hiện nút "Đặt mục tiêu quỹ".
/// - Chưa đặt & không phải admin: ẩn hẳn.
class GoalCard extends ConsumerWidget {
  const GoalCard({super.key, required this.group});

  final FundGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meId = ref.watch(authRepositoryProvider).currentUser?.id ?? '';
    final iAmAdmin = ref.watch(groupRepositoryProvider).isAdmin(meId);

    if (!group.hasGoal) {
      if (!iAmAdmin) return const SizedBox.shrink();
      return Card(
        child: ListTile(
          leading: const Icon(Icons.flag_outlined),
          title: const Text('Đặt mục tiêu quỹ'),
          subtitle: const Text('VD: gom đủ tiền đi chơi, mua đồ chung…'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _showGoalDialog(context, ref, group),
        ),
      );
    }

    final scheme = Theme.of(context).colorScheme;
    final percent = (group.goalProgress * 100).round();
    final reached = group.goalProgress >= 1;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(reached ? Icons.emoji_events : Icons.flag,
                    color: scheme.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    group.goalName?.isNotEmpty == true
                        ? 'Mục tiêu: ${group.goalName}'
                        : 'Mục tiêu quỹ',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                if (iAmAdmin)
                  PopupMenuButton<String>(
                    tooltip: 'Tuỳ chọn mục tiêu',
                    onSelected: (v) {
                      if (v == 'edit') {
                        _showGoalDialog(context, ref, group);
                      } else if (v == 'delete') {
                        _confirmDelete(context, ref);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Sửa mục tiêu')),
                      PopupMenuItem(value: 'delete', child: Text('Xoá mục tiêu')),
                    ],
                  )
                else
                  const SizedBox(width: 8),
              ],
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: group.goalProgress,
                  minHeight: 10,
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${formatMoney(group.balance)} / ${formatMoney(group.goalAmount)}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  Text(
                    '$percent%',
                    style: TextStyle(
                      color: scheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                reached
                    ? '🎉 Đã đạt mục tiêu!'
                    : 'Còn thiếu ${formatMoney(group.goalRemaining)}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: reached ? scheme.primary : scheme.onSurfaceVariant,
                      fontWeight: reached ? FontWeight.w600 : null,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xoá mục tiêu?'),
        content: const Text('Thanh tiến độ sẽ không còn hiển thị.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            onPressed: () {
              ref.read(groupRepositoryProvider).setGoal(amount: 0);
              Navigator.of(dialogContext).pop();
            },
            child: const Text('Xoá'),
          ),
        ],
      ),
    );
  }
}

/// Mở dialog đặt / sửa mục tiêu quỹ. Prefill nếu nhóm đã có mục tiêu.
void _showGoalDialog(BuildContext context, WidgetRef ref, FundGroup group) {
  final nameCtl = TextEditingController(text: group.goalName ?? '');
  final amountCtl = TextEditingController(
    text: group.hasGoal ? formatPlain(group.goalAmount) : '',
  );
  final formKey = GlobalKey<FormState>();

  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(group.hasGoal ? 'Sửa mục tiêu quỹ' : 'Đặt mục tiêu quỹ'),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: nameCtl,
              decoration: const InputDecoration(
                labelText: 'Tên mục tiêu (tuỳ chọn)',
                hintText: 'VD: Đi Đà Lạt',
                prefixIcon: Icon(Icons.flag_outlined),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: amountCtl,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [ThousandsFormatter()],
              decoration: const InputDecoration(
                labelText: 'Số tiền mục tiêu',
                prefixIcon: Icon(Icons.savings),
                suffixText: '₫',
              ),
              validator: (_) =>
                  parseMoney(amountCtl.text) <= 0 ? 'Nhập số tiền mục tiêu' : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Huỷ'),
        ),
        FilledButton(
          onPressed: () {
            if (!formKey.currentState!.validate()) return;
            ref.read(groupRepositoryProvider).setGoal(
                  amount: parseMoney(amountCtl.text),
                  name: nameCtl.text.trim().isEmpty ? null : nameCtl.text.trim(),
                );
            Navigator.of(dialogContext).pop();
          },
          child: const Text('Lưu'),
        ),
      ],
    ),
  );
}
