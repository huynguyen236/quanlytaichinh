import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../providers/app_providers.dart';
import '../utils/avatar_icons.dart';

/// Trang thông tin cá nhân: xem/sửa tên, đổi ảnh đại diện, đổi mật khẩu.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authRepositoryProvider);
    final user = auth.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Chưa đăng nhập')),
      );
    }

    final color = colorForKey(user.id);

    return Scaffold(
      appBar: AppBar(title: const Text('Thông tin cá nhân')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // ── Avatar ─────────────────────────────
          Center(
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 52,
                  backgroundColor: color.withValues(alpha: 0.15),
                  foregroundColor: color,
                  backgroundImage: user.avatarUrl != null
                      ? NetworkImage(user.avatarUrl!)
                      : null,
                  child: user.avatarUrl == null
                      ? Text(user.initial,
                          style: const TextStyle(
                              fontSize: 40, fontWeight: FontWeight.bold))
                      : null,
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Material(
                    color: Theme.of(context).colorScheme.primary,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => _changeAvatar(context, ref),
                      child: const Padding(
                        padding: EdgeInsets.all(8),
                        child: Icon(Icons.camera_alt,
                            size: 18, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(user.name,
                style: Theme.of(context).textTheme.titleLarge),
          ),
          Center(
            child: Text(user.email,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: Theme.of(context).hintColor)),
          ),
          const SizedBox(height: 28),

          // ── Đổi tên ────────────────────────────
          Card(
            child: ListTile(
              leading: const Icon(Icons.badge_outlined),
              title: const Text('Tên hiển thị'),
              subtitle: Text(user.name),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () => _editName(context, ref, user.name),
            ),
          ),

          // ── Email (chỉ xem) ────────────────────
          Card(
            child: ListTile(
              leading: const Icon(Icons.email_outlined),
              title: const Text('Email'),
              subtitle: Text(user.email),
            ),
          ),

          // ── Đổi mật khẩu ───────────────────────
          Card(
            child: ListTile(
              leading: const Icon(Icons.lock_outline),
              title: const Text('Đổi mật khẩu'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _changePassword(context, ref),
            ),
          ),

          const SizedBox(height: 12),

          // ── Đăng xuất ──────────────────────────
          OutlinedButton.icon(
            onPressed: () => _confirmLogout(context, ref),
            icon: const Icon(Icons.logout),
            label: const Text('Đăng xuất'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
          ),
        ],
      ),
    );
  }

  /// Chọn ảnh từ thư viện rồi upload làm avatar.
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
      await ref.read(authRepositoryProvider).uploadAvatar(picked.path);
      // Tải lại danh sách nhóm để avatar mới hiện ở mọi nơi (thành viên nhóm...).
      await ref.read(groupRepositoryProvider).loadGroups();
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(content: Text('Đã cập nhật ảnh đại diện')),
      );
    } catch (e) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(content: Text(_clean(e))),
      );
    }
  }

  /// Sửa tên hiển thị qua dialog.
  Future<void> _editName(
      BuildContext context, WidgetRef ref, String current) async {
    final controller = TextEditingController(text: current);
    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Đổi tên hiển thị'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Tên hiển thị',
            prefixIcon: Icon(Icons.person_outline),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );

    if (newName == null || newName.isEmpty || newName == current) return;
    if (!context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(authRepositoryProvider).updateProfile(newName);
      // Tải lại nhóm để tên mới đồng bộ ở danh sách thành viên.
      await ref.read(groupRepositoryProvider).loadGroups();
      messenger.showSnackBar(
        const SnackBar(content: Text('Đã cập nhật tên hiển thị')),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(_clean(e))));
    }
  }

  /// Đổi mật khẩu qua bottom sheet (3 ô: hiện tại, mới, xác nhận).
  Future<void> _changePassword(BuildContext context, WidgetRef ref) async {
    final currentCtl = TextEditingController();
    final newCtl = TextEditingController();
    final confirmCtl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        bool submitting = false;
        return StatefulBuilder(
          builder: (context, setState) => Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 8,
              bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
            ),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Đổi mật khẩu',
                      style: Theme.of(sheetContext).textTheme.titleLarge),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: currentCtl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Mật khẩu hiện tại',
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                    validator: (v) => (v == null || v.isEmpty)
                        ? 'Nhập mật khẩu hiện tại'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: newCtl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Mật khẩu mới',
                      prefixIcon: Icon(Icons.lock_reset),
                    ),
                    validator: (v) => (v == null || v.length < 4)
                        ? 'Mật khẩu mới tối thiểu 4 ký tự'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: confirmCtl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Xác nhận mật khẩu mới',
                      prefixIcon: Icon(Icons.lock_reset),
                    ),
                    validator: (v) =>
                        v != newCtl.text ? 'Mật khẩu xác nhận không khớp' : null,
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: submitting
                        ? null
                        : () async {
                            if (!formKey.currentState!.validate()) return;
                            setState(() => submitting = true);
                            final messenger =
                                ScaffoldMessenger.of(sheetContext);
                            final navigator = Navigator.of(sheetContext);
                            try {
                              await ref
                                  .read(authRepositoryProvider)
                                  .changePassword(
                                      currentCtl.text, newCtl.text);
                              navigator.pop();
                              messenger.showSnackBar(const SnackBar(
                                  content: Text('Đổi mật khẩu thành công')));
                            } catch (e) {
                              setState(() => submitting = false);
                              messenger.showSnackBar(
                                  SnackBar(content: Text(_clean(e))));
                            }
                          },
                    child: submitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Cập nhật'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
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

  /// Bỏ tiền tố "Exception: " cho thông báo lỗi gọn gàng.
  String _clean(Object e) =>
      e.toString().replaceFirst('Exception: ', '');
}
