import 'member.dart';
import 'split_bill.dart';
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
    this.splits = const [],
    this.settlements = const [],
    this.avatarUrl,
    this.goalAmount = 0,
    this.goalName,
  });

  final String id;
  final String name;

  /// Mã mời, vd "QUY-8AF3".
  final String inviteCode;

  /// Ảnh đại diện nhóm (null = chưa có → dùng icon mặc định).
  final String? avatarUrl;

  /// Số dư hiện tại (đồng).
  final int balance;

  /// Mục tiêu quỹ: số tiền cần đạt (0 = chưa đặt) và tên gợi nhớ.
  final int goalAmount;
  final String? goalName;

  final List<Member> members;
  final List<GroupTransaction> transactions;

  /// Các khoản chia tiền (Splitwise) trong nhóm.
  final List<SplitBill> splits;

  /// Các lần trả nợ đã ghi nhận, dùng để cấn trừ dư nợ.
  final List<Settlement> settlements;

  /// Số dư chia tiền ròng của mỗi thành viên (đồng), tính từ [splits] và
  /// [settlements]. Dương = được nhận (người khác nợ mình); âm = mình nợ.
  ///
  /// Quy ước: người trả đã ứng [SplitBill.totalAmount] nên +totalAmount; mỗi
  /// người tiêu phần của mình nên -share. Một lần trả nợ làm bên trả +amount
  /// (bớt nợ) và bên nhận -amount (bớt phần được nhận).
  Map<String, int> get splitNetByUser {
    final net = <String, int>{};
    void add(String userId, int delta) =>
        net.update(userId, (v) => v + delta, ifAbsent: () => delta);

    for (final bill in splits) {
      add(bill.payerUserId, bill.totalAmount);
      for (final s in bill.shares) {
        add(s.userId, -s.amount);
      }
    }
    for (final st in settlements) {
      add(st.fromUserId, st.amount);
      add(st.toUserId, -st.amount);
    }
    return net;
  }

  int get totalIncome => transactions
      .where((t) => t.type == TxType.income)
      .fold(0, (s, t) => s + t.amount);

  int get totalExpense => transactions
      .where((t) => t.type == TxType.expense)
      .fold(0, (s, t) => s + t.amount);

  /// Đã đặt mục tiêu chưa.
  bool get hasGoal => goalAmount > 0;

  /// Tiến độ đạt mục tiêu, kẹp trong [0, 1]. 0 nếu chưa đặt mục tiêu.
  double get goalProgress =>
      goalAmount <= 0 ? 0 : (balance / goalAmount).clamp(0.0, 1.0);

  /// Số tiền còn thiếu để đạt mục tiêu (>= 0).
  int get goalRemaining =>
      goalAmount <= 0 ? 0 : (goalAmount - balance).clamp(0, goalAmount);

  FundGroup copyWith({
    String? name,
    int? balance,
    List<Member>? members,
    List<GroupTransaction>? transactions,
    List<SplitBill>? splits,
    List<Settlement>? settlements,
    String? avatarUrl,
    int? goalAmount,
    String? goalName,
  }) {
    return FundGroup(
      id: id,
      name: name ?? this.name,
      inviteCode: inviteCode,
      balance: balance ?? this.balance,
      members: members ?? this.members,
      transactions: transactions ?? this.transactions,
      splits: splits ?? this.splits,
      settlements: settlements ?? this.settlements,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      goalAmount: goalAmount ?? this.goalAmount,
      goalName: goalName ?? this.goalName,
    );
  }
}
