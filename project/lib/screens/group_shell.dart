import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import 'fund_screen.dart';
import 'group_dashboard_screen.dart';
import 'manage_group_screen.dart';
import 'split_bill_screen.dart';

/// Vỏ chứa của MỘT nhóm cụ thể (route `/group/:gid`).
///
/// Nhóm nằm trong route → chỉ cần bấm vào nhóm một lần là vào hẳn "không gian"
/// của nhóm đó. Bottom-nav bên dưới (Tổng quan / Quỹ / Quản lý) đều thuộc nhóm
/// này, không phải quay lại Trang chủ để đổi màn nữa.
///
/// Khi vào (và khi [groupId] đổi) sẽ gọi `selectGroup(groupId)` để các màn con
/// đọc `currentGroup` lấy đúng nhóm.
class GroupShell extends ConsumerStatefulWidget {
  const GroupShell({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<GroupShell> createState() => _GroupShellState();
}

class _GroupShellState extends ConsumerState<GroupShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    // Set trước khi build các tab → currentGroup đã đúng ngay ở frame đầu.
    ref.read(groupRepositoryProvider).selectGroup(widget.groupId);
  }

  @override
  void didUpdateWidget(GroupShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.groupId != widget.groupId) {
      ref.read(groupRepositoryProvider).selectGroup(widget.groupId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          GroupDashboardScreen(),
          FundScreen(),
          SplitBillScreen(),
          ManageGroupScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Tổng quan',
          ),
          NavigationDestination(
            icon: Icon(Icons.savings_outlined),
            selectedIcon: Icon(Icons.savings),
            label: 'Quỹ nhóm',
          ),
          NavigationDestination(
            icon: Icon(Icons.call_split_outlined),
            selectedIcon: Icon(Icons.call_split),
            label: 'Chia tiền',
          ),
          NavigationDestination(
            icon: Icon(Icons.manage_accounts_outlined),
            selectedIcon: Icon(Icons.manage_accounts),
            label: 'Quản lý',
          ),
        ],
      ),
    );
  }
}
