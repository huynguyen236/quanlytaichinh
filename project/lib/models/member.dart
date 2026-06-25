/// Vai trò trong nhóm.
class MemberRole {
  static const admin = 'admin';
  static const member = 'member';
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
