import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../providers/app_providers.dart';
import '../utils/avatar_icons.dart';
import '../utils/formatters.dart';
import '../utils/qr_decoder.dart';
import '../widgets/empty_state.dart';

/// Mở bottom sheet nhập mã tham gia nhóm.
Future<void> showJoinByCodeSheet(BuildContext context, WidgetRef ref) {
  final controller = TextEditingController();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 8,
        bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Tham gia nhóm',
              style: Theme.of(sheetContext).textTheme.titleLarge),
          const SizedBox(height: 16),
          TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              labelText: 'Mã nhóm',
              hintText: 'VD: QUY-8AF3',
              prefixIcon: Icon(Icons.vpn_key),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _scanQrFromImage(sheetContext, controller),
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Quét QR từ ảnh'),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () => _join(sheetContext, ref, controller.text),
            child: const Text('Tham gia'),
          ),
        ],
      ),
    ),
  );
}

/// Chọn một ảnh QR từ máy/thư viện, giải mã và điền mã vào [controller].
/// Dùng giải mã thuần Dart nên chạy được trên Windows desktop (không cần camera).
Future<void> _scanQrFromImage(
    BuildContext sheetContext, TextEditingController controller) async {
  final messenger = ScaffoldMessenger.of(sheetContext);
  final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
  if (picked == null) return;

  final raw = decodeQrFromImage(picked.path);
  if (raw == null) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Không đọc được mã QR trong ảnh')),
    );
    return;
  }
  controller.text = extractInviteCode(raw);
  messenger.showSnackBar(
    const SnackBar(content: Text('Đã đọc mã từ ảnh')),
  );
}

/// Gọi tham gia nhóm bằng [code], có phản hồi thành công / lỗi.
Future<void> _join(BuildContext sheetContext, WidgetRef ref, String code) async {
  final trimmed = code.trim();
  final messenger = ScaffoldMessenger.of(sheetContext);
  if (trimmed.isEmpty) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Vui lòng nhập hoặc quét mã nhóm')),
    );
    return;
  }
  final auth = ref.read(authRepositoryProvider);
  Navigator.of(sheetContext).pop();
  try {
    await ref.read(groupRepositoryProvider).joinByCode(trimmed, auth.currentUser!);
    messenger.showSnackBar(
      const SnackBar(content: Text('Đã tham gia nhóm')),
    );
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(content: Text('Không tham gia được: mã không đúng?')),
    );
  }
}

/// HomeScreen: danh sách nhóm.
/// Bấm vào nhóm → push /group/:gid (GroupShell tự chọn nhóm theo route).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupRepo = ref.watch(groupRepositoryProvider);
    final groups = groupRepo.groups;
    // Người đang đăng nhập — để biết họ có phải admin của từng nhóm không
    // và hiển thị avatar ở góc trên.
    final me = ref.watch(authRepositoryProvider).currentUser;
    final meId = me?.id ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nhóm của tôi'),
        actions: [
          IconButton(
            tooltip: 'Hôm nay ăn gì?',
            onPressed: () => context.push('/lucky-wheel'),
            icon: const Icon(Icons.casino_outlined),
          ),
          PopupMenuButton<String>(
            tooltip: 'Tài khoản',
            icon: CircleAvatar(
              radius: 16,
              backgroundColor: colorForKey(meId).withValues(alpha: 0.15),
              foregroundColor: colorForKey(meId),
              backgroundImage:
                  me?.avatarUrl != null ? NetworkImage(me!.avatarUrl!) : null,
              child: me?.avatarUrl == null
                  ? Text(me?.initial ?? '?',
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.bold))
                  : null,
            ),
            onSelected: (value) {
              if (value == 'profile') context.push('/profile');
              if (value == 'logout') _confirmLogout(context, ref);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'profile',
                child: ListTile(
                  leading: Icon(Icons.person_outline),
                  title: Text('Trang cá nhân'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'logout',
                child: ListTile(
                  leading: Icon(Icons.logout),
                  title: Text('Đăng xuất'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: groups.isEmpty
          ? EmptyState(
              icon: Icons.groups_outlined,
              message: 'Bạn chưa tham gia nhóm nào',
              actions: [
                FilledButton.icon(
                  onPressed: () => context.push('/create-group'),
                  icon: const Icon(Icons.add),
                  label: const Text('Tạo nhóm mới'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => showJoinByCodeSheet(context, ref),
                  icon: const Icon(Icons.group_add),
                  label: const Text('Tham gia bằng mã'),
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemCount: groups.length + 1, // +1 cho row nút ở cuối
              itemBuilder: (context, index) {
                if (index < groups.length) {
                  final g = groups[index];
                  return _GroupCard(
                    groupId: g.id,
                    avatarUrl: g.avatarUrl,
                    name: g.name,
                    // Mọi thành viên đều xem được mã mời để rủ người khác.
                    inviteCode: g.inviteCode,
                    memberCount: g.members.length,
                    balance: g.balance,
                    onTap: () => context.push('/group/${g.id}'),
                  );
                }
                // Hàng cuối: nút tạo / tham gia
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.push('/create-group'),
                          icon: const Icon(Icons.add),
                          label: const Text('Tạo nhóm'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => showJoinByCodeSheet(context, ref),
                          icon: const Icon(Icons.group_add),
                          label: const Text('Tham gia'),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  void _confirmLogout(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Đăng xuất?'),
        content: const Text('Bạn sẽ cần đăng nhập lại để tiếp tục.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              ref.read(authRepositoryProvider).logout();
              context.go('/login');
            },
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
  }
}

/// Card hiển thị tóm tắt một nhóm trong danh sách.
class _GroupCard extends StatelessWidget {
  const _GroupCard({
    required this.groupId,
    required this.avatarUrl,
    required this.name,
    required this.inviteCode,
    required this.memberCount,
    required this.balance,
    required this.onTap,
  });

  final String groupId;
  final String? avatarUrl;
  final String name;
  // null = người xem không phải admin → giấu mã mời.
  final String? inviteCode;
  final int memberCount;
  final int balance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = colorForKey(groupId);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: color.withValues(alpha: 0.15),
                foregroundColor: color,
                backgroundImage:
                    avatarUrl != null ? NetworkImage(avatarUrl!) : null,
                child: avatarUrl == null
                    ? Icon(iconForGroup(groupId), size: 28)
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 2),
                    
                    Text('$memberCount thành viên · $inviteCode',
                        style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 4),
                    Text(
                      'Số dư: ${formatMoney(balance)}',
                      style: TextStyle(
                        color: balance >= 0 ? scheme.primary : scheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
