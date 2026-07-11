import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/notification_service.dart';
import 'providers/app_providers.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class QuyNhomApp extends ConsumerWidget {
  const QuyNhomApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    // Tự động nhắc trả nợ: mỗi khi dữ liệu nhóm đổi, tính tổng nợ của người
    // đang đăng nhập và bắn thông báo nếu có (chỉ khi số nợ thay đổi).
    ref.listen(groupRepositoryProvider, (_, next) {
      final userId = ref.read(authRepositoryProvider).currentUser?.id;
      if (userId == null) return;
      final s = next.splitDebtSummary(userId);
      NotificationService.instance.syncDebtReminder(
        totalDebt: s.total,
        groupCount: s.groupCount,
      );
    });
    return MaterialApp.router(
      title: 'Quỹ Nhóm',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}
