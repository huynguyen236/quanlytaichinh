import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/transaction.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state.dart';

class FundDetailScreen extends ConsumerStatefulWidget {
  const FundDetailScreen({super.key});

  @override
  ConsumerState<FundDetailScreen> createState() => _FundDetailScreenState();
}

class _FundDetailScreenState extends ConsumerState<FundDetailScreen> {
  String? _memberFilter; // userId
  DateTimeRange? _range;

  @override
  Widget build(BuildContext context) {
    final group = ref.watch(groupRepositoryProvider);
    final current = group.currentGroup;
    final scheme = Theme.of(context).colorScheme;

    final incomes = (current?.transactions ?? [])
        .where((t) => t.type == TxType.income)
        .where((t) => _memberFilter == null || t.byUserId == _memberFilter)
        .where((t) => _range == null || _inRange(t.date, _range!))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết quỹ')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: _memberFilter,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Thành viên',
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Tất cả')),
                      for (final m in current?.members ?? [])
                        DropdownMenuItem(value: m.userId, child: Text(m.name)),
                    ],
                    onChanged: (v) => setState(() => _memberFilter = v),
                  ),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: _pickRange,
                  icon: const Icon(Icons.date_range),
                  label: Text(_range == null ? 'Thời gian' : 'Đã lọc'),
                ),
              ],
            ),
          ),
          if (_range != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Chip(
                  label: Text('${formatDate(_range!.start)} – ${formatDate(_range!.end)}'),
                  onDeleted: () => setState(() => _range = null),
                ),
              ),
            ),
          const Divider(height: 1),
          Expanded(
            child: incomes.isEmpty
                ? const EmptyState(
                    icon: Icons.savings_outlined,
                    message: 'Chưa có lần đóng quỹ nào khớp bộ lọc.',
                  )
                : ListView.builder(
                    itemCount: incomes.length,
                    itemBuilder: (context, i) {
                      final t = incomes[i];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: scheme.income.withValues(alpha: 0.15),
                          child: Icon(Icons.savings, color: scheme.income),
                        ),
                        title: Text(_memberName(group.members, t.byUserId)),
                        subtitle: Text('${t.category} · ${formatDateTime(t.date)}'),
                        trailing: Text(
                          '+${formatMoney(t.amount)}',
                          style: TextStyle(color: scheme.income, fontWeight: FontWeight.bold),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: _range,
    );
    if (picked != null) setState(() => _range = picked);
  }

  bool _inRange(DateTime d, DateTimeRange r) {
    final start = DateTime(r.start.year, r.start.month, r.start.day);
    final end = DateTime(r.end.year, r.end.month, r.end.day, 23, 59, 59);
    return !d.isBefore(start) && !d.isAfter(end);
  }

  String _memberName(List<dynamic> members, String userId) {
    for (final m in members) {
      if (m.userId == userId) return m.name as String;
    }
    return '—';
  }
}
