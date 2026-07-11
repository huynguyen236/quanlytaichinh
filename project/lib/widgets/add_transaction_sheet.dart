import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/transaction.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Mở bottom sheet thêm giao dịch Thu/Chi (dùng chung cho Home & Quỹ nhóm).
Future<void> showAddTransactionSheet(
  BuildContext context, {
  TxType initialType = TxType.expense,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _AddTransactionSheet(initialType: initialType),
  );
}

class _AddTransactionSheet extends ConsumerStatefulWidget {
  const _AddTransactionSheet({required this.initialType});

  final TxType initialType;

  @override
  ConsumerState<_AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends ConsumerState<_AddTransactionSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();

  late TxType _type;
  late String _category;
  late bool _canExpense; // admin hoặc thủ quỹ mới được chi tiền
  DateTime _date = DateTime.now();

  List<String> get _categories =>
      _type == TxType.income ? incomeCategories : expenseCategories;

  @override
  void initState() {
    super.initState();
    final group = ref.read(groupRepositoryProvider);
    final auth = ref.read(authRepositoryProvider);
    _canExpense = group.canExpense(auth.currentUser?.id ?? '');
    // Không được chi → chỉ tạo khoản Thu
    _type = _canExpense ? widget.initialType : TxType.income;
    _category = _categories.first;
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _onTypeChanged(TxType type) {
    setState(() {
      _type = type;
      _category = _categories.first;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final auth = ref.read(authRepositoryProvider);
    final group = ref.read(groupRepositoryProvider);
    group.addTransaction(
      type: _type,
      amount: parseMoney(_amount.text),
      category: _category,
      date: _date,
      byUserId: auth.currentUser?.id ?? 'u1',
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 8,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Thêm giao dịch', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            // Admin/thủ quỹ chọn được Thu/Chi; thành viên thường chỉ Thu (đóng quỹ)
            if (_canExpense)
              SegmentedButton<TxType>(
                segments: [
                  ButtonSegment(
                    value: TxType.income,
                    label: const Text('Thu'),
                    icon: Icon(Icons.south_west, color: scheme.income),
                  ),
                  ButtonSegment(
                    value: TxType.expense,
                    label: const Text('Chi'),
                    icon: Icon(Icons.north_east, color: scheme.expense),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (s) => _onTypeChanged(s.first),
              )
            else
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.south_west, color: scheme.income),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text('Khoản đóng quỹ (Thu)\nChỉ admin/thủ quỹ mới được chi tiền'),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _amount,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [ThousandsFormatter()],
              decoration: const InputDecoration(
                labelText: 'Số tiền',
                prefixIcon: Icon(Icons.payments),
                suffixText: '₫',
              ),
              validator: (_) => parseMoney(_amount.text) <= 0 ? 'Nhập số tiền' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(
                labelText: 'Danh mục',
                prefixIcon: Icon(Icons.category),
              ),
              items: [
                for (final c in _categories) DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: (v) => setState(() => _category = v ?? _category),
            ),
            const SizedBox(height: 16),
            TextFormField(
              readOnly: true,
              onTap: _pickDate,
              controller: TextEditingController(text: formatDate(_date)),
              decoration: const InputDecoration(
                labelText: 'Ngày',
                prefixIcon: Icon(Icons.calendar_today),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _note,
              decoration: const InputDecoration(
                labelText: 'Ghi chú (tuỳ chọn)',
                prefixIcon: Icon(Icons.notes),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _save,
              child: Text(_type == TxType.income ? 'Lưu khoản thu' : 'Lưu khoản chi'),
            ),
          ],
        ),
      ),
    );
  }
}
