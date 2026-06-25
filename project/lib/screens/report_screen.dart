import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state.dart';

enum _Period { thisMonth, lastMonth, custom }

class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key});

  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  _Period _period = _Period.thisMonth;
  DateTimeRange? _customRange;

  static const _palette = [
    Color(0xFF00696D),
    Color(0xFF7D5260),
    Color(0xFF386A20),
    Color(0xFFB3261E),
    Color(0xFF8C4A00),
    Color(0xFF4A4458),
  ];

  DateTimeRange get _range {
    final now = DateTime.now();
    switch (_period) {
      case _Period.thisMonth:
        return DateTimeRange(
          start: DateTime(now.year, now.month, 1),
          end: DateTime(now.year, now.month + 1, 0),
        );
      case _Period.lastMonth:
        return DateTimeRange(
          start: DateTime(now.year, now.month - 1, 1),
          end: DateTime(now.year, now.month, 0),
        );
      case _Period.custom:
        return _customRange ??
            DateTimeRange(start: DateTime(now.year, now.month, 1), end: now);
    }
  }

  @override
  Widget build(BuildContext context) {
    final group = ref.watch(groupRepositoryProvider);
    final breakdown = group.categoryBreakdown(range: _range);
    final total = breakdown.values.fold(0, (s, v) => s + v);
    final entries = breakdown.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      appBar: AppBar(title: const Text('Báo cáo thu chi')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<_Period>(
            segments: const [
              ButtonSegment(value: _Period.thisMonth, label: Text('Tháng này')),
              ButtonSegment(value: _Period.lastMonth, label: Text('Tháng trước')),
              ButtonSegment(value: _Period.custom, label: Text('Tùy chọn')),
            ],
            selected: {_period},
            onSelectionChanged: (s) async {
              final p = s.first;
              if (p == _Period.custom) {
                final picked = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                  initialDateRange: _customRange,
                );
                if (picked == null) return;
                setState(() {
                  _customRange = picked;
                  _period = p;
                });
              } else {
                setState(() => _period = p);
              }
            },
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              '${formatDate(_range.start)} – ${formatDate(_range.end)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const SizedBox(height: 16),
          if (entries.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: EmptyState(
                icon: Icons.pie_chart_outline,
                message: 'Không có khoản chi nào trong khoảng thời gian này.',
              ),
            )
          else ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text('Tổng chi: ${formatMoney(total)}',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 200,
                      child: PieChart(
                        PieChartData(
                          sectionsSpace: 2,
                          centerSpaceRadius: 48,
                          sections: [
                            for (var i = 0; i < entries.length; i++)
                              PieChartSectionData(
                                value: entries[i].value.toDouble(),
                                color: _palette[i % _palette.length],
                                radius: 48,
                                title: '${(entries[i].value / total * 100).round()}%',
                                titleStyle: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Chi tiết theo danh mục',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            for (var i = 0; i < entries.length; i++)
              ListTile(
                leading: CircleAvatar(
                  radius: 12,
                  backgroundColor: _palette[i % _palette.length],
                ),
                title: Text(entries[i].key),
                trailing: Text(
                  '${formatMoney(entries[i].value)}  ·  ${(entries[i].value / total * 100).round()}%',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
          ],
        ],
      ),
    );
  }
}