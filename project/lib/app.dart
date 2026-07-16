import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'router.dart';
import 'theme/app_theme.dart';

class QuyNhomApp extends ConsumerWidget {
  const QuyNhomApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    // Nhắc trả nợ được xử lý ngay trong app qua DebtReminderBanner trên
    // dashboard — không dùng thông báo hệ thống (Android/iOS).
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
