/// Loại giao dịch: Thu (vào quỹ) / Chi (ra khỏi quỹ).
enum TxType {
  income('Thu'),
  expense('Chi');

  const TxType(this.label);
  final String label;
}

/// Một giao dịch của quỹ nhóm. Số tiền luôn lưu dạng int (đồng).
class GroupTransaction {
  const GroupTransaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.category,
    required this.date,
    required this.byUserId,
    this.note,
  });

  final String id;
  final TxType type;
  final int amount;
  final String category;
  final String? note;
  final DateTime date;

  /// Người thực hiện giao dịch.
  final String byUserId;

  bool get isIncome => type == TxType.income;
}

/// Danh mục gợi ý theo loại giao dịch.
const incomeCategories = <String>['Đóng quỹ', 'Hoàn tiền', 'Khác'];

const expenseCategories = <String>[
  'Ăn uống',
  'Xăng xe',
  'Khách sạn',
  'Vé tham quan',
  'Mua sắm',
  'Khác',
];
