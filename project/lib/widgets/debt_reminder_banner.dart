import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/group.dart';
import '../providers/app_providers.dart';
import '../utils/formatters.dart';

/// Banner nhắc nợ **trong app** (không dùng thông báo hệ thống Android/iOS).
///
/// Hiện ngay trên dashboard khi người đang đăng nhập còn nợ tiền chia
/// (Splitwise) trong nhóm này. Số dư ròng < 0 nghĩa là mình đang nợ.
/// Hết nợ (>= 0) thì banner tự ẩn.
class DebtReminderBanner extends ConsumerWidget {
  const DebtReminderBanner({super.key, required this.group});

  final FundGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final myId = ref.watch(authRepositoryProvider).currentUser?.id ?? '';
    final myNet = group.splitNetByUser[myId] ?? 0;

    // Chỉ nhắc khi mình đang nợ (net âm).
    if (myNet >= 0) return const SizedBox.shrink();

    final debt = -myNet;
    final scheme = Theme.of(context).colorScheme;

    return Card(
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          children: [
            Icon(Icons.notifications_active, color: scheme.onErrorContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bạn còn nợ tiền chia',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: scheme.onErrorContainer,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Còn ${formatMoney(debt)} trong nhóm này. '
                    'Nhớ thanh toán khi tiện nhé!',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onErrorContainer,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
