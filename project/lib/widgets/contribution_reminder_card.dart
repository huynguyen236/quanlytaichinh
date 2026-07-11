import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/group.dart';
import '../utils/formatters.dart';
import '../utils/reminders.dart';

/// Thẻ "Nhắc đóng quỹ" trên dashboard nhóm.
///
/// Chỉ hiện khi nhóm đã đặt mục tiêu quỹ. Phần công bằng mỗi người =
/// `goalAmount / số thành viên`; ai đóng góp (contributed) thấp hơn phần này thì
/// được liệt kê kèm số còn thiếu và nút "Nhắc" (copy lời nhắc vào clipboard).
///
/// Lưu ý: đây là quỹ chính, độc lập hoàn toàn với dư nợ chia tiền.
class ContributionReminderCard extends StatelessWidget {
  const ContributionReminderCard({super.key, required this.group});

  final FundGroup group;

  @override
  Widget build(BuildContext context) {
    if (!group.hasGoal || group.members.isEmpty) {
      return const SizedBox.shrink();
    }

    final fairShare = group.goalAmount ~/ group.members.length;
    final behind = group.members
        .where((m) => m.contributed < fairShare)
        .map((m) => (member: m, missing: fairShare - m.contributed))
        .toList();

    final scheme = Theme.of(context).colorScheme;

    if (behind.isEmpty) {
      return Card(
        child: ListTile(
          leading: Icon(Icons.verified, color: scheme.primary),
          title: const Text('Cả nhóm đã đóng đủ phần 🎉'),
          subtitle:
              Text('Phần công bằng: ${formatMoney(fairShare)}/người'),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.notifications_active, color: scheme.tertiary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Nhắc đóng quỹ',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              'Phần công bằng: ${formatMoney(fairShare)}/người',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 4),
            for (final row in behind)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(row.member.name),
                subtitle: Text(
                  'Còn thiếu ${formatMoney(row.missing)}',
                  style: TextStyle(color: scheme.error),
                ),
                trailing: TextButton.icon(
                  onPressed: () => _remind(context, row.member.name, row.missing),
                  icon: const Icon(Icons.notifications_none, size: 18),
                  label: const Text('Nhắc'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _remind(BuildContext context, String name, int missing) async {
    final msg = contributionReminderMessage(
      name: name,
      amount: missing,
      groupName: group.name,
      goalName: group.goalName,
    );
    await Clipboard.setData(ClipboardData(text: msg));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã copy lời nhắc')),
    );
  }
}
