import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/transaction.dart';
import '../providers/app_providers.dart';
import '../widgets/add_transaction_sheet.dart';
import '../widgets/spin_wheel.dart';

/// 🎡 Vòng quay may mắn — chọn ngẫu nhiên món ăn hôm nay.
///
/// Vòng quay tự vẽ nằm trong widget [SpinWheel] (dùng chung với "ai trả tiền").
/// Danh sách món lấy từ [foodOptionsProvider] (chỉnh được ngay trên màn hình).
class LuckyWheelScreen extends ConsumerStatefulWidget {
  const LuckyWheelScreen({super.key});

  @override
  ConsumerState<LuckyWheelScreen> createState() => _LuckyWheelScreenState();
}

class _LuckyWheelScreenState extends ConsumerState<LuckyWheelScreen> {
  int? _resultIndex;
  final _newFood = TextEditingController();

  @override
  void dispose() {
    _newFood.dispose();
    super.dispose();
  }

  void _onResult(int index) {
    final options = ref.read(foodOptionsProvider);
    setState(() => _resultIndex = index);
    _showResult(options[index]);
  }

  void _showResult(String food) {
    final hasGroup = ref.read(groupRepositoryProvider).hasGroup;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hôm nay ăn 🍜'),
        content: Text(
          food,
          textAlign: TextAlign.center,
          style: Theme.of(dialogContext).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Quay lại'),
          ),
          if (hasGroup)
            FilledButton.icon(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                // Mở sẵn form Chi — danh mục đầu tiên là "Ăn uống".
                showAddTransactionSheet(context, initialType: TxType.expense);
              },
              icon: const Icon(Icons.savings),
              label: const Text('Ghi vào quỹ'),
            ),
        ],
      ),
    );
  }

  void _addFood() {
    final text = _newFood.text.trim();
    if (text.isEmpty) return;
    final current = ref.read(foodOptionsProvider);
    if (current.contains(text)) {
      _newFood.clear();
      return;
    }
    ref.read(foodOptionsProvider.notifier).state = [...current, text];
    _newFood.clear();
  }

  void _removeFood(String food) {
    final current = ref.read(foodOptionsProvider);
    ref.read(foodOptionsProvider.notifier).state =
        current.where((f) => f != food).toList();
    setState(() => _resultIndex = null);
  }

  @override
  Widget build(BuildContext context) {
    final options = ref.watch(foodOptionsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Hôm nay ăn gì? 🎡')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(child: SpinWheel(options: options, onResult: _onResult)),
          const SizedBox(height: 16),
          if (options.length < 2)
            Center(
              child: Text(
                'Thêm ít nhất 2 món để quay',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            )
          else if (_resultIndex != null && _resultIndex! < options.length)
            Center(
              child: Text(
                'Kết quả: ${options[_resultIndex!]}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          const Divider(height: 32),
          Text('Danh sách món (${options.length})',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final food in options)
                Chip(
                  label: Text(food),
                  onDeleted: () => _removeFood(food),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _newFood,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _addFood(),
                  decoration: const InputDecoration(
                    labelText: 'Thêm món mới',
                    hintText: 'VD: Lẩu Thái',
                    prefixIcon: Icon(Icons.restaurant),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _addFood,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
