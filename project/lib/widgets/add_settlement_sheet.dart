import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/member.dart';
import '../providers/app_providers.dart';
import '../utils/formatters.dart';

/// Mở bottom sheet ghi nhận một lần trả nợ.
/// Có thể điền sẵn [initialFrom], [initialTo], [initialAmount] khi bấm "Trả"
/// từ danh sách dư nợ.
Future<void> showAddSettlementSheet(
  BuildContext context, {
  String? initialFrom,
  String? initialTo,
  int? initialAmount,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _AddSettlementSheet(
      initialFrom: initialFrom,
      initialTo: initialTo,
      initialAmount: initialAmount,
    ),
  );
}

class _AddSettlementSheet extends ConsumerStatefulWidget {
  const _AddSettlementSheet({
    this.initialFrom,
    this.initialTo,
    this.initialAmount,
  });

  final String? initialFrom;
  final String? initialTo;
  final int? initialAmount;

  @override
  ConsumerState<_AddSettlementSheet> createState() =>
      _AddSettlementSheetState();
}

class _AddSettlementSheetState extends ConsumerState<_AddSettlementSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();

  String? _fromId;
  String? _toId;
  DateTime _date = DateTime.now();
  String? _error;
  bool _saving = false;

  List<Member> get _members =>
      ref.read(groupRepositoryProvider).currentGroup?.members ?? [];

  @override
  void initState() {
    super.initState();
    final members = _members;
    final myId = ref.read(authRepositoryProvider).currentUser?.id;
    _fromId = widget.initialFrom ??
        (members.any((m) => m.userId == myId)
            ? myId
            : (members.isNotEmpty ? members.first.userId : null));
    _toId = widget.initialTo;
    if (widget.initialAmount != null && widget.initialAmount! > 0) {
      _amount.text = formatPlain(widget.initialAmount!);
    }
  }

  @override
  void dispose() {
    _amount.dispose();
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

  Future<void> _save() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    if (_fromId == null || _toId == null) {
      setState(() => _error = 'Chọn người trả và người nhận');
      return;
    }
    if (_fromId == _toId) {
      setState(() => _error = 'Người trả và người nhận phải khác nhau');
      return;
    }

    setState(() => _saving = true);
    try {
      await ref.read(groupRepositoryProvider).addSettlement(
            fromUserId: _fromId!,
            toUserId: _toId!,
            amount: parseMoney(_amount.text),
            date: _date,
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
              Text('Ghi nhận trả nợ',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _fromId,
                decoration: const InputDecoration(
                  labelText: 'Người trả',
                  prefixIcon: Icon(Icons.arrow_upward),
                ),
                items: [
                  for (final m in members)
                    DropdownMenuItem(value: m.userId, child: Text(m.name)),
                ],
                onChanged: (v) => setState(() => _fromId = v),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _toId,
                decoration: const InputDecoration(
                  labelText: 'Người nhận',
                  prefixIcon: Icon(Icons.arrow_downward),
                ),
                items: [
                  for (final m in members)
                    DropdownMenuItem(value: m.userId, child: Text(m.name)),
                ],
                onChanged: (v) => setState(() => _toId = v),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amount,
                keyboardType: TextInputType.number,
                inputFormatters: [ThousandsFormatter()],
                decoration: const InputDecoration(
                  labelText: 'Số tiền',
                  prefixIcon: Icon(Icons.payments),
                  suffixText: '₫',
                ),
                validator: (_) =>
                    parseMoney(_amount.text) <= 0 ? 'Nhập số tiền' : null,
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
                    : const Text('Lưu'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
