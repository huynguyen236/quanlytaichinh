/// Một khoản chi cần chia tiền (kiểu Splitwise).
/// Người trả ([payerUserId]) đã ứng tiền; các thành viên trong [shares] "nợ"
/// lại phần của mình. Không đụng tới số dư quỹ chung.
class SplitBill {
  const SplitBill({
    required this.id,
    required this.payerUserId,
    required this.title,
    required this.totalAmount,
    required this.date,
    required this.createdByUserId,
    required this.shares,
    this.note,
  });

  final String id;

  /// Người đã ứng tiền trả khoản này.
  final String payerUserId;

  final String title;
  final int totalAmount;
  final DateTime date;
  final String? note;

  /// Người tạo khoản chia (dùng để kiểm tra quyền xoá).
  final String createdByUserId;

  /// Phần mỗi thành viên phải gánh. Tổng các [SplitShare.amount] = [totalAmount].
  final List<SplitShare> shares;

  factory SplitBill.fromJson(Map<String, dynamic> json) {
    final sharesJson = json['shares'] as List<dynamic>? ?? [];
    return SplitBill(
      id: json['id'] as String,
      payerUserId: json['payerUserId'] as String,
      title: json['title'] as String,
      totalAmount: (json['totalAmount'] as num).toInt(),
      date: DateTime.parse(json['date'] as String),
      note: json['note'] as String?,
      createdByUserId: json['createdByUserId'] as String,
      shares: sharesJson
          .map((s) => SplitShare.fromJson(s as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// Phần một thành viên phải gánh trong một [SplitBill].
class SplitShare {
  const SplitShare({required this.userId, required this.amount});

  final String userId;
  final int amount;

  factory SplitShare.fromJson(Map<String, dynamic> json) => SplitShare(
        userId: json['userId'] as String,
        amount: (json['amount'] as num).toInt(),
      );
}

/// Ghi nhận một lần "trả nợ": [fromUserId] trả cho [toUserId] một khoản.
/// Dùng để cấn trừ dư nợ phát sinh từ các [SplitBill].
class Settlement {
  const Settlement({
    required this.id,
    required this.fromUserId,
    required this.toUserId,
    required this.amount,
    required this.date,
    this.note,
  });

  final String id;
  final String fromUserId;
  final String toUserId;
  final int amount;
  final DateTime date;
  final String? note;

  factory Settlement.fromJson(Map<String, dynamic> json) => Settlement(
        id: json['id'] as String,
        fromUserId: json['fromUserId'] as String,
        toUserId: json['toUserId'] as String,
        amount: (json['amount'] as num).toInt(),
        date: DateTime.parse(json['date'] as String),
        note: json['note'] as String?,
      );
}
