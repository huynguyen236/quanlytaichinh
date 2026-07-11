import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/member.dart';
import '../providers/app_providers.dart';
import '../utils/formatters.dart';

/// Cách chia một khoản chi cho các thành viên.
enum SplitMode { equal, amount, ratio }

/// Mở bottom sheet tạo một khoản chia tiền (Splitwise).
/// [initialPayerId] điền sẵn người trả (dùng khi mở từ vòng quay "ai trả tiền").
Future<void> showAddSplitSheet(
  BuildContext context, {
  String? initialPayerId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _AddSplitSheet(initialPayerId: initialPayerId),
  );
}

class _AddSplitSheet extends ConsumerStatefulWidget {
  const _AddSplitSheet({this.initialPayerId});

  final String? initialPayerId;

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

  SplitMode _mode = SplitMode.equal;

  /// Chế độ Theo phần: làm tròn mỗi phần về bội số 1.000₫ cho số đẹp.
  bool _roundToThousand = true;

  /// userId → tham gia chia (chế độ Chia đều).
  final _included = <String, bool>{};

  /// userId → ô nhập số tiền (chế độ Theo số tiền).
  final _amountCtls = <String, TextEditingController>{};

  /// userId → ô nhập "phần"/trọng số (chế độ Theo phần).
  final _weightCtls = <String, TextEditingController>{};

  List<Member> get _members =>
      ref.read(groupRepositoryProvider).currentGroup?.members ?? [];

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authRepositoryProvider);
    final members = _members;
    final myId = auth.currentUser?.id;
    final preset = widget.initialPayerId;
    _payerId = (preset != null && members.any((m) => m.userId == preset))
        ? preset
        : (members.any((m) => m.userId == myId)
            ? myId!
            : (members.isNotEmpty ? members.first.userId : ''));
    for (final m in members) {
      _included[m.userId] = true;
      _amountCtls[m.userId] = TextEditingController();
      _weightCtls[m.userId] = TextEditingController(text: '1');
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _total.dispose();
    _note.dispose();
    for (final c in _amountCtls.values) {
      c.dispose();
    }
    for (final c in _weightCtls.values) {
      c.dispose();
    }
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

  /// Tính phần mỗi người theo chế độ đang chọn. Bỏ các phần bằng 0.
  /// Với chế độ chia đều / theo phần, phần dư (do làm tròn) dồn cho người đầu
  /// tiên để tổng luôn khớp [total] (thoả ràng buộc backend Σ = total).
  Map<String, int> _computeShares(int total) {
    switch (_mode) {
      case SplitMode.equal:
        final ids = _members
            .where((m) => _included[m.userId] == true)
            .map((m) => m.userId)
            .toList();
        return _distributeEqually(total, ids);

      case SplitMode.amount:
        final result = <String, int>{};
        for (final m in _members) {
          final v = parseMoney(_amountCtls[m.userId]!.text);
          if (v > 0) result[m.userId] = v;
        }
        return result;

      case SplitMode.ratio:
        final weights = <String, int>{};
        for (final m in _members) {
          final w = int.tryParse(_weightCtls[m.userId]!.text.trim()) ?? 0;
          if (w > 0) weights[m.userId] = w;
        }
        return _ratioShares(total, weights, unit: _roundToThousand ? 1000 : 1);
    }
  }

  /// Chia [total] theo [weights] bằng thuật toán *largest-remainder*, làm tròn
  /// mỗi phần về bội số của [unit] (VD 1000₫). Nhờ largest-remainder, tổng các
  /// phần luôn khớp [total] (thoả ràng buộc backend). Nếu [total] không chia hết
  /// cho [unit] thì phần đồng lẻ được dồn vào một người (người có phần dư lớn
  /// nhất) — không có cách nào để mọi người đều tròn mà tổng vẫn khớp.
  Map<String, int> _ratioShares(int total, Map<String, int> weights,
      {int unit = 1}) {
    final sumW = weights.values.fold(0, (s, w) => s + w);
    if (sumW <= 0 || total <= 0) return {};
    final ids = weights.keys.toList();

    final units = total ~/ unit; // số "đơn vị" nguyên cần chia
    final leftover = total - units * unit; // đồng lẻ (0 khi unit = 1)

    final floors = <String, int>{};
    final fracs = <String, double>{};
    var assigned = 0;
    for (final id in ids) {
      final exact = units * weights[id]! / sumW;
      floors[id] = exact.floor();
      fracs[id] = exact - floors[id]!;
      assigned += floors[id]!;
    }
    // Phát nốt các đơn vị còn thiếu cho người có phần thập phân lớn nhất.
    final order = ids.toList()..sort((a, b) => fracs[b]!.compareTo(fracs[a]!));
    final remain = units - assigned;
    for (var i = 0; i < remain; i++) {
      floors[order[i]] = floors[order[i]]! + 1;
    }

    final result = {for (final id in ids) id: floors[id]! * unit};
    if (leftover > 0) {
      final first = order.isNotEmpty ? order.first : ids.first;
      result[first] = result[first]! + leftover;
    }
    return result;
  }

  /// Chia đều [total] cho [ids]; phần dư dồn cho người đầu.
  Map<String, int> _distributeEqually(int total, List<String> ids) {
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
    final shares = _computeShares(total);
    if (shares.isEmpty) {
      setState(() => _error = 'Chọn ít nhất một người để chia');
      return;
    }
    final sum = shares.values.fold(0, (s, v) => s + v);
    if (sum != total) {
      setState(() => _error =
          'Tổng phần chia (${formatMoney(sum)}) phải bằng tổng tiền (${formatMoney(total)})');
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
    final shares = _computeShares(total);
    final sum = shares.values.fold(0, (s, v) => s + v);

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
              const SizedBox(height: 20),
              // Chọn chế độ chia
              SegmentedButton<SplitMode>(
                segments: const [
                  ButtonSegment(value: SplitMode.equal, label: Text('Chia đều')),
                  ButtonSegment(value: SplitMode.amount, label: Text('Số tiền')),
                  ButtonSegment(value: SplitMode.ratio, label: Text('Theo phần')),
                ],
                selected: {_mode},
                onSelectionChanged: (s) => setState(() => _mode = s.first),
              ),
              const SizedBox(height: 12),
              _buildModeHint(context, total, sum),
              if (_mode == SplitMode.ratio)
                SwitchListTile(
                  value: _roundToThousand,
                  onChanged: (v) => setState(() => _roundToThousand = v),
                  title: const Text('Làm tròn đến nghìn'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              const SizedBox(height: 4),
              for (final m in members) _memberRow(m, shares),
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

  /// Dòng gợi ý theo chế độ: số người / tình trạng khớp tổng.
  Widget _buildModeHint(BuildContext context, int total, int sum) {
    final scheme = Theme.of(context).colorScheme;
    if (_mode == SplitMode.amount) {
      final ok = total > 0 && sum == total;
      return Align(
        alignment: Alignment.centerLeft,
        child: Text(
          'Đã nhập ${formatMoney(sum)} / ${formatMoney(total)}',
          style: TextStyle(
            color: ok ? scheme.primary : scheme.error,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }
    final count = _computeShares(total).length;
    final label = _mode == SplitMode.equal
        ? 'Chia đều cho ($count người)'
        : 'Theo phần ($count người)';
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(label, style: Theme.of(context).textTheme.titleMedium),
    );
  }

  /// Dòng một thành viên, hình thức tuỳ chế độ chia.
  Widget _memberRow(Member m, Map<String, int> shares) {
    switch (_mode) {
      case SplitMode.equal:
        return CheckboxListTile(
          value: _included[m.userId] ?? false,
          onChanged: (v) => setState(() => _included[m.userId] = v ?? false),
          title: Text(m.name),
          subtitle: shares.containsKey(m.userId)
              ? Text('Gánh ${formatMoney(shares[m.userId]!)}')
              : null,
          dense: true,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
        );

      case SplitMode.amount:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(child: Text(m.name)),
              SizedBox(
                width: 140,
                child: TextField(
                  controller: _amountCtls[m.userId],
                  keyboardType: TextInputType.number,
                  inputFormatters: [ThousandsFormatter()],
                  onChanged: (_) => setState(() {}),
                  textAlign: TextAlign.right,
                  decoration: const InputDecoration(
                    isDense: true,
                    suffixText: '₫',
                    hintText: '0',
                  ),
                ),
              ),
            ],
          ),
        );

      case SplitMode.ratio:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(child: Text(m.name)),
              // Số tiền quy đổi từ "phần".
              Text(
                shares.containsKey(m.userId)
                    ? '≈ ${formatMoney(shares[m.userId]!)}'
                    : '—',
                style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 72,
                child: TextField(
                  controller: _weightCtls[m.userId],
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  textAlign: TextAlign.center,
                  decoration: const InputDecoration(
                    isDense: true,
                    labelText: 'Phần',
                  ),
                ),
              ),
            ],
          ),
        );
    }
  }
}
