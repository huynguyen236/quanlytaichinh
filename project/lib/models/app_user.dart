/// Người dùng đang đăng nhập (mock).
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.avatarUrl,
  });

  final String id;
  final String name;
  final String email;
  final String? avatarUrl;

  /// Chữ cái đầu để hiển thị avatar khi không có ảnh.
  String get initial => name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

  /// Tạo bản sao với một vài field được thay đổi.
  AppUser copyWith({String? name, String? email, String? avatarUrl}) => AppUser(
        id: id,
        name: name ?? this.name,
        email: email ?? this.email,
        avatarUrl: avatarUrl ?? this.avatarUrl,
      );
}
