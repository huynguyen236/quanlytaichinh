import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/member.dart';
import '../providers/app_providers.dart';
import '../widgets/add_split_sheet.dart';
import '../widgets/empty_state.dart';
import '../widgets/spin_wheel.dart';

/// 🎡 Vòng quay "ai trả tiền" — chọn ngẫu nhiên một thành viên phải trả, rồi
/// cho phép tạo luôn một khoản chia với người đó là người trả.
class WhoPaysWheelScreen extends ConsumerStatefulWidget {
  const WhoPaysWheelScreen({super.key});

  @override
  ConsumerState<WhoPaysWheelScreen> createState() => _WhoPaysWheelScreenState();
}

class _WhoPaysWheelScreenState extends ConsumerState<WhoPaysWheelScreen> {
  Member? _result;

  void _onResult(int index, List<Member> members) {
    final picked = members[index];
    setState(() => _result = picked);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Người trả hôm nay 🎉'),
        content: Text(
          picked.name,
          textAlign: TextAlign.center,
          style: Theme.of(dialogContext).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Đóng'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              showAddSplitSheet(context, initialPayerId: picked.userId);
            },
            icon: const Icon(Icons.call_split),
            label: const Text('Tạo khoản chia'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final members =
        ref.watch(groupRepositoryProvider).currentGroup?.members ?? const [];

    return Scaffold(
      appBar: AppBar(title: const Text('Ai trả tiền? 🎡')),
      body: members.length < 2
          ? const Padding(
              padding: EdgeInsets.all(24),
              child: EmptyState(
                icon: Icons.groups,
                message: 'Cần ít nhất 2 thành viên để quay.',
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Center(
                  child: SpinWheel(
                    options: [for (final m in members) m.name],
                    onResult: (i) => _onResult(i, members),
                  ),
                ),
                const SizedBox(height: 16),
                if (_result != null)
                  Center(
                    child: Text(
                      'Kết quả: ${_result!.name} trả tiền',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
              ],
            ),
    );
  }
}
