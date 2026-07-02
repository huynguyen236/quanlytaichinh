import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/member.dart';
import '../providers/app_providers.dart';
import '../utils/formatters.dart';

/// Mở bottom sheet tạo một khoản chia tiền (Splitwise).
Future<void> showAddSplitSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _AddSplitSheet(),
  );
}

class _AddSplitSheet extends ConsumerStatefulWidget {
  const _AddSplitSheet();

  @override
  ConsumerState<_AddSplitSheet> createState() => _AddSplitSheetState();
}

class _AddSplitSheetState extends ConsumerState<_AddSplitSheet> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _total = TextEditingController();
  final _note = TextEditingController();

  late String _payerId;
  DateTime _date = DateTime.now();
  String? _error;
  bool _saving = false;

  /// userId → có tham gia chia khoản này không.
  final _included = <String, bool>{};

  List<Member> get _members =>
      ref.read(groupRepositoryProvider).currentGroup?.members ?? [];

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authRepositoryProvider);
    final members = _members;
    final myId = auth.currentUser?.id;
    _payerId = members.any((m) => m.userId == myId)
        ? myId!
        : (members.isNotEmpty ? members.first.userId : '');
    for (final m in members) {
      _included[m.userId] = true;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _total.dispose();
    _note.dispose();
    super.dispose();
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

  /// Chia đều [total] cho các thành viên được chọn; phần dư cộng dồn cho người
  /// đầu tiên để tổng luôn khớp.
  Map<String, int> _equalShares(int total) {
    final ids = _members
        .where((m) => _included[m.userId] == true)
        .map((m) => m.userId)
        .toList();
    final result = <String, int>{};
    if (ids.isEmpty || total <= 0) return result;
    final base = total ~/ ids.length;
    final remainder = total - base * ids.length;
    for (var i = 0; i < ids.length; i++) {
      result[ids[i]] = base + (i == 0 ? remainder : 0);
    }
    return result;
  }

  Future<void> _save() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;

    final total = parseMoney(_total.text);
    final shares = _equalShares(total);
    if (shares.isEmpty) {
      setState(() => _error = 'Chọn ít nhất một người để chia');
      return;
    }

    setState(() => _saving = true);
    try {
      await ref.read(groupRepositoryProvider).addSplit(
            payerUserId: _payerId,
            title: _title.text.trim(),
            totalAmount: total,
            date: _date,
            shares: shares.entries
                .map((e) => {'userId': e.key, 'amount': e.value})
                .toList(),
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
          );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final members = _members;
    final total = parseMoney(_total.text);
    final perHead = _equalShares(total);
    final selectedCount = perHead.length;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 8,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Thêm khoản chia',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextFormField(
                controller: _title,
                decoration: const InputDecoration(
                  labelText: 'Tên khoản chi',
                  prefixIcon: Icon(Icons.receipt_long),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Nhập tên khoản chi' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _total,
                keyboardType: TextInputType.number,
                inputFormatters: [ThousandsFormatter()],
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Tổng tiền',
                  prefixIcon: Icon(Icons.payments),
                  suffixText: '₫',
                ),
                validator: (_) =>
                    parseMoney(_total.text) <= 0 ? 'Nhập số tiền' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _payerId.isEmpty ? null : _payerId,
                decoration: const InputDecoration(
                  labelText: 'Người trả',
                  prefixIcon: Icon(Icons.account_balance_wallet),
                ),
                items: [
                  for (final m in members)
                    DropdownMenuItem(value: m.userId, child: Text(m.name)),
                ],
                onChanged: (v) => setState(() => _payerId = v ?? _payerId),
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
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Chia đều cho ($selectedCount người)',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 4),
              for (final m in members)
                CheckboxListTile(
                  value: _included[m.userId] ?? false,
                  onChanged: (v) =>
                      setState(() => _included[m.userId] = v ?? false),
                  title: Text(m.name),
                  subtitle: perHead.containsKey(m.userId)
                      ? Text('Gánh ${formatMoney(perHead[m.userId]!)}')
                      : null,
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Lưu khoản chia'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
