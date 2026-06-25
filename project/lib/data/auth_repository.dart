import 'package:flutter/foundation.dart'; // cần để dùng ChangeNotifier

import '../models/app_user.dart';
import 'api_service.dart';

/// Repository xác thực THẬT — gọi API lên ASP.NET Core.
/// Thay thế MockAuthRepository khi BE đã sẵn sàng.
class AuthRepository extends ChangeNotifier {
  // Biến lưu token và thông tin user trong bộ nhớ
  String? _token;
  AppUser? _user;

  // Các getter để màn hình khác đọc được dữ liệu
  String? get token => _token;
  AppUser? get currentUser => _user;
  bool get hasToken => _token != null; // dùng để kiểm tra đã đăng nhập chưa

  /// Chuyển map JSON { id, name, email, avatarUrl } thành AppUser.
  AppUser _userFromMap(Map<String, dynamic> map) => AppUser(
        id: map['id'] as String,
        name: map['name'] as String,
        email: map['email'] as String,
        avatarUrl: map['avatarUrl'] as String?,
      );

  /// Đăng nhập — gọi POST /api/auth/login
  Future<void> login(String email, String password) async {
    // Gọi API, nhận về JSON từ server
    final data = await ApiService.login(email, password);

    // Lấy token từ JSON: data['token']
    _token = data['token'] as String;

    // Lấy thông tin user từ JSON: data['user']
    _user = _userFromMap(data['user'] as Map<String, dynamic>);

    // Thông báo cho UI biết dữ liệu đã thay đổi → UI tự render lại
    notifyListeners();
  }

  /// Đăng ký — gọi POST /api/auth/register
  Future<void> register(String name, String email, String password) async {
    final data = await ApiService.register(name, email, password);

    _token = data['token'] as String;
    _user = _userFromMap(data['user'] as Map<String, dynamic>);

    notifyListeners();
  }

  /// Cập nhật tên hiển thị — gọi PUT /api/profile
  Future<void> updateProfile(String name) async {
    if (_token == null) return;
    final data = await ApiService.updateProfile(_token!, name);
    _user = _userFromMap(data);
    notifyListeners();
  }

  /// Đổi mật khẩu — gọi PUT /api/profile/password
  Future<void> changePassword(
      String currentPassword, String newPassword) async {
    if (_token == null) return;
    await ApiService.changePassword(_token!, currentPassword, newPassword);
    // Không đổi state — chỉ cần không ném lỗi là thành công.
  }

  /// Đổi ảnh đại diện — gọi POST /api/profile/avatar
  Future<void> uploadAvatar(String filePath) async {
    if (_token == null) return;
    final data = await ApiService.uploadUserAvatar(_token!, filePath);
    _user = _userFromMap(data);
    notifyListeners();
  }

  /// Đăng xuất — xóa token và user khỏi bộ nhớ
  void logout() {
    _token = null;
    _user = null;
    notifyListeners(); // UI tự điều hướng về màn hình login
  }
}