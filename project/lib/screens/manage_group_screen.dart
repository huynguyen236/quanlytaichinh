import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/group.dart';
import '../models/member.dart';
import '../providers/app_providers.dart';
import '../utils/avatar_icons.dart';
import '../widgets/empty_state.dart';
import '../widgets/member_tile.dart';

class ManageGroupScreen extends ConsumerWidget {
  const ManageGroupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final group = ref.watch(groupRepositoryProvider);
    final auth = ref.watch(authRepositoryProvider);

    if (!group.hasGroup) {
      return Scaffold(
        appBar: AppBar(title: const Text('Quản lý nhóm')),
        body: const EmptyState(
          icon: Icons.manage_accounts_outlined,
          message: 'Chưa có nhóm để quản lý.',
        ),
      );
    }

    final current = group.currentGroup!;
    final meId = auth.currentUser?.id ?? 'u1';
    final iAmAdmin = group.isAdmin(meId);

    return Scaffold(
      appBar: AppBar(title: const Text('Quản lý nhóm')),
      body: ListView(
        children: [
          Card(
            margin: const EdgeInsets.all(16),
            child: ListTile(
              leading: _GroupAvatar(
                group: current,
                canEdit: iAmAdmin,
                onEdit: () => _changeAvatar(context, ref),
              ),
              title: Text(current.name),
              subtitle: Text('Mã nhóm: ${current.inviteCode}'),
            ),
          ),
          // Avatar nhóm cỡ lớn, căn giữa
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 16),
            child: Column(
              children: [
                _GroupAvatar(
                  group: current,
                  canEdit: iAmAdmin,
                  onEdit: () => _changeAvatar(context, ref),
                  radius: 48,
                ),
                const SizedBox(height: 8),
                Text(current.name,
                    style: Theme.of(context).textTheme.titleLarge),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text('Thành viên (${current.members.length})',
                    style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
          ),
          for (final m in current.members)
            MemberTile(
              member: m,
              trailing: iAmAdmin && m.userId != meId
                  ? PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'remove') {
                          _confirmRemove(context, ref, m);
                        } else {
                          // value là vai trò đích: member | treasurer | admin
                          _setRole(context, ref, m, value);
                        }
                      },
                      itemBuilder: (_) => [
                        for (final role in const [
                          MemberRole.member,
                          MemberRole.treasurer,
                          MemberRole.admin,
                        ])
                          CheckedPopupMenuItem(
                            value: role,
                            checked: m.role == role,
                            child: Text('Đặt làm ${MemberRole.label(role)}'),
                          ),
                        const PopupMenuDivider(),
                        const PopupMenuItem(
                            value: 'remove', child: Text('Xóa khỏi nhóm')),
                      ],
                    )
                  : Chip(
                      label: Text(m.roleLabel),
                      visualDensity: VisualDensity.compact,
                    ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showInvite(context, current.name, current.inviteCode),
        icon: const Icon(Icons.person_add),
        label: const Text('Mời thành viên'),
      ),
    );
  }

  void _showInvite(BuildContext context, String groupName, String code) {
    final link = 'quynhom://join/$code';
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Mời vào "$groupName"',
                  style: Theme.of(sheetContext).textTheme.titleLarge),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: QrImageView(data: link, size: 160),
              ),
              const SizedBox(height: 16),
              Text('Mã mời',
                  style: Theme.of(sheetContext).textTheme.labelLarge),
              const SizedBox(height: 4),
              SelectableText(code,
                  style: Theme.of(sheetContext).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 3,
                      )),
              const SizedBox(height: 4),
              SelectableText(link),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: '$code\n$link'));
                  if (!sheetContext.mounted) return;
                  ScaffoldMessenger.of(sheetContext).showSnackBar(
                    const SnackBar(content: Text('Đã copy')),
                  );
                },
                icon: const Icon(Icons.copy),
                label: const Text('Copy mã / link'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Chọn ảnh từ thư viện rồi upload làm avatar nhóm.
  Future<void> _changeAvatar(BuildContext context, WidgetRef ref) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );
    if (picked == null) return; // người dùng huỷ
    if (!context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      const SnackBar(content: Text('Đang tải ảnh lên...')),
    );
    try {
      await ref.read(groupRepositoryProvider).uploadGroupAvatar(picked.path);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(content: Text('Đã cập nhật ảnh nhóm')),
      );
    } catch (e) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(content: Text('Lỗi: $e')),
      );
    }
  }

  void _setRole(BuildContext context, WidgetRef ref, Member m, String role) {
    if (m.role == role) return; // đã đúng vai trò
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Đổi vai trò'),
        content: Text('Đặt "${m.name}" làm ${MemberRole.label(role)}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              final messenger = ScaffoldMessenger.of(context);
              try {
                await ref
                    .read(groupRepositoryProvider)
                    .setMemberRole(m.userId, role);
              } catch (e) {
                messenger.showSnackBar(SnackBar(
                    content:
                        Text(e.toString().replaceFirst('Exception: ', ''))));
              }
            },
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
  }

  void _confirmRemove(BuildContext context, WidgetRef ref, Member m) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa thành viên'),
        content: Text('Xóa "${m.name}" khỏi nhóm?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            onPressed: () {
              ref.read(groupRepositoryProvider).removeMember(m.userId);
              Navigator.of(dialogContext).pop();
            },
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
  }
}

/// Avatar nhóm: hiện ảnh thật nếu có [FundGroup.avatarUrl], không thì icon mặc định.
/// Admin ([canEdit]) thấy thêm huy hiệu máy ảnh và bấm được để đổi ảnh.
class _GroupAvatar extends StatelessWidget {
  const _GroupAvatar({
    required this.group,
    required this.canEdit,
    required this.onEdit,
    this.radius = 24,
  });

  final FundGroup group;
  final bool canEdit;
  final VoidCallback onEdit;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final color = colorForKey(group.id);
    final avatar = CircleAvatar(
      radius: radius,
      backgroundColor: color.withValues(alpha: 0.15),
      foregroundColor: color,
      backgroundImage:
          group.avatarUrl != null ? NetworkImage(group.avatarUrl!) : null,
      child: group.avatarUrl == null
          ? Icon(iconForGroup(group.id), size: radius * 1.1)
          : null,
    );

    if (!canEdit) return avatar;

    // Huy hiệu máy ảnh to theo bán kính avatar.
    final badge = radius * 0.38;
    // Admin: bọc thêm huy hiệu máy ảnh ở góc.
    return GestureDetector(
      onTap: onEdit,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          avatar,
          Positioned(
            right: -2,
            bottom: -2,
            child: CircleAvatar(
              radius: badge,
              backgroundColor: Theme.of(context).colorScheme.primary,
              child: Icon(Icons.camera_alt,
                  size: badge * 1.2, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
