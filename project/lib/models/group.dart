import 'member.dart';
import 'transaction.dart';

/// Một nhóm quỹ chung.
class FundGroup {
  const FundGroup({
    required this.id,
    required this.name,
    required this.inviteCode,
    required this.balance,
    required this.members,
    required this.transactions,
    this.avatarUrl,
  });

  final String id;
  final String name;

  /// Mã mời, vd "QUY-8AF3".
  final String inviteCode;

  /// Ảnh đại diện nhóm (null = chưa có → dùng icon mặc định).
  final String? avatarUrl;

  /// Số dư hiện tại (đồng).
  final int balance;

  final List<Member> members;
  final List<GroupTransaction> transactions;

  int get totalIncome => transactions
      .where((t) => t.type == TxType.income)
      .fold(0, (s, t) => s + t.amount);

  int get totalExpense => transactions
      .where((t) => t.type == TxType.expense)
      .fold(0, (s, t) => s + t.amount);

  FundGroup copyWith({
    String? name,
    int? balance,
    List<Member>? members,
    List<GroupTransaction>? transactions,
    String? avatarUrl,
  }) {
    return FundGroup(
      id: id,
      name: name ?? this.name,
      inviteCode: inviteCode,
      balance: balance ?? this.balance,
      members: members ?? this.members,
      transactions: transactions ?? this.transactions,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }
}
