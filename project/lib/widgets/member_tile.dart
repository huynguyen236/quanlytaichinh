import 'package:flutter/material.dart';

import '../models/member.dart';
import '../utils/avatar_icons.dart';
import '../utils/formatters.dart';

/// Một dòng thành viên: avatar · tên · (đóng góp hoặc vai trò) · trailing tuỳ chọn.
class MemberTile extends StatelessWidget {
  const MemberTile({
    super.key,
    required this.member,
    this.showContribution = false,
    this.trailing,
  });

  final Member member;

  /// Hiển thị số tiền đã đóng góp ở subtitle thay vì vai trò.
  final bool showContribution;

  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final color = colorForKey(member.userId);
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.15),
        foregroundColor: color,
        backgroundImage:
            member.avatarUrl != null ? NetworkImage(member.avatarUrl!) : null,
        child: member.avatarUrl == null
            ? Icon(iconForMember(member.userId), size: 22)
            : null,
      ),
      title: Text(member.name),
      subtitle: showContribution
          ? Text('Đã đóng ${formatMoney(member.contributed)}')
          : Text(member.isAdmin ? 'Admin' : 'Thành viên'),
      trailing: trailing ??
          (showContribution
              ? null
              : Chip(
                  label: Text(member.isAdmin ? 'Admin' : 'Thành viên'),
                  visualDensity: VisualDensity.compact,
                )),
    );
  }
}
