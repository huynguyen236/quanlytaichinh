import 'package:flutter/material.dart';

/// Chọn icon + màu cho avatar một cách ổn định theo "khoá" (id hoặc tên).
/// Cùng một khoá luôn ra cùng một icon → mỗi người / mỗi nhóm có icon riêng,
/// không cần lưu trữ gì thêm.

/// Hàm băm đơn giản, ổn định (không dùng [String.hashCode] vì có thể đổi
/// giữa các phiên chạy).
int _stableHash(String key) {
  var h = 0;
  for (final code in key.runes) {
    h = (h * 31 + code) & 0x7fffffff;
  }
  return h;
}

/// Bộ icon dành cho thành viên.
const _memberIcons = <IconData>[
  Icons.person,
  Icons.face,
  Icons.face_2,
  Icons.face_3,
  Icons.face_4,
  Icons.face_5,
  Icons.face_6,
  Icons.sentiment_satisfied,
  Icons.emoji_emotions,
  Icons.account_circle,
];

/// Bộ icon dành cho nhóm.
const _groupIcons = <IconData>[
  Icons.groups,
  Icons.diversity_3,
  Icons.savings,
  Icons.account_balance_wallet,
  Icons.home,
  Icons.school,
  Icons.work,
  Icons.sports_esports,
  Icons.travel_explore,
  Icons.favorite,
];

/// Bảng màu dùng chung cho avatar.
const _avatarColors = <Color>[
  Color(0xFF1565C0),
  Color(0xFF00897B),
  Color(0xFF6A1B9A),
  Color(0xFFD84315),
  Color(0xFF2E7D32),
  Color(0xFFAD1457),
  Color(0xFF455A64),
  Color(0xFFF9A825),
];

IconData iconForMember(String key) =>
    _memberIcons[_stableHash(key) % _memberIcons.length];

IconData iconForGroup(String key) =>
    _groupIcons[_stableHash(key) % _groupIcons.length];

Color colorForKey(String key) =>
    _avatarColors[_stableHash(key) % _avatarColors.length];
