import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../utils/formatters.dart';

/// Dịch vụ thông báo cục bộ (local notification).
///
/// Dùng để **tự động nhắc chính người dùng** về khoản nợ chia tiền của họ:
/// mỗi khi dữ liệu nhóm tải xong mà tổng nợ thay đổi, bắn một thông báo lên
/// khay hệ thống. Không cần backend — thông báo hiện trên máy người đang đăng
/// nhập (tự nhắc bản thân).
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  /// Tổng nợ đã thông báo gần nhất → tránh bắn lại liên tục mỗi lần rebuild.
  int _lastNotifiedDebt = 0;

  static const _debtChannelId = 'debt_reminder';
  static const _debtNotificationId = 1001;

  /// Khởi tạo plugin + xin quyền (gọi một lần lúc khởi động app).
  Future<void> init() async {
    if (_ready) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(android: android, iOS: ios),
      );
      await _requestPermission();
      _ready = true;
    } catch (e) {
      // Nền tảng không hỗ trợ (VD desktop) → bỏ qua, app vẫn chạy.
      debugPrint('NotificationService.init lỗi: $e');
    }
  }

  Future<void> _requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    await ios?.requestPermissions(alert: true, badge: true, sound: true);
  }

  /// Đồng bộ trạng thái nợ: chỉ thông báo khi tổng nợ > 0 và **khác** lần trước.
  /// Hết nợ (tổng = 0) thì gỡ thông báo và reset.
  Future<void> syncDebtReminder({
    required int totalDebt,
    required int groupCount,
  }) async {
    if (!_ready) return;
    if (totalDebt <= 0) {
      _lastNotifiedDebt = 0;
      await _plugin.cancel(id: _debtNotificationId);
      return;
    }
    if (totalDebt == _lastNotifiedDebt) return;
    _lastNotifiedDebt = totalDebt;

    final where = groupCount > 1 ? ' ở $groupCount nhóm' : '';
    await _show(
      title: 'Nhắc trả nợ',
      body: 'Bạn đang nợ ${formatMoney(totalDebt)}$where. '
          'Nhớ thanh toán khi tiện nhé!',
    );
  }

  Future<void> _show({required String title, required String body}) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _debtChannelId,
        'Nhắc trả nợ',
        channelDescription: 'Tự động nhắc khi bạn còn nợ tiền chia trong nhóm',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    try {
      await _plugin.show(
        id: _debtNotificationId,
        title: title,
        body: body,
        notificationDetails: details,
      );
    } catch (e) {
      debugPrint('NotificationService.show lỗi: $e');
    }
  }
}
