/// Vai trò trong nhóm.
/// - [member]: chỉ đóng quỹ (Thu).
/// - [treasurer] (thủ quỹ): được Chi tiền, nhưng không chia tiền / quản lý nhóm.
/// - [admin]: toàn quyền.
class MemberRole {
  static const admin = 'admin';
  static const treasurer = 'treasurer';
  static const member = 'member';

  /// Nhãn tiếng Việt của vai trò.
  static String label(String role) => switch (role) {
        admin => 'Admin',
        treasurer => 'Thủ quỹ',
        _ => 'Thành viên',
      };
}

/// Một thành viên của nhóm quỹ.
class Member {
  const Member({
    required this.userId,
    required this.name,
    this.avatarUrl,
    this.role = MemberRole.member,
    this.contributed = 0,
  });

  final String userId;
  final String name;
  final String? avatarUrl;

  /// "admin" | "member"
  final String role;

  /// Tổng đã đóng vào quỹ (đồng).
  final int contributed;

  bool get isAdmin => role == MemberRole.admin;
  bool get isTreasurer => role == MemberRole.treasurer;

  /// Được phép Chi tiền: admin hoặc thủ quỹ.
  bool get canExpense => isAdmin || isTreasurer;

  /// Nhãn vai trò hiển thị.
  String get roleLabel => MemberRole.label(role);

  String get initial => name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

  Member copyWith({String? role, int? contributed, String? name}) {
    return Member(
      userId: userId,
      name: name ?? this.name,
      avatarUrl: avatarUrl,
      role: role ?? this.role,
      contributed: contributed ?? this.contributed,
    );
  }
}
