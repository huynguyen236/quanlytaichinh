import 'formatters.dart';

/// Các hàm thuần tạo câu nhắc để copy vào clipboard (dán qua Zalo/Messenger).
/// Tách riêng để dễ chỉnh lời văn và tái dùng ở nhiều màn.

/// Nhắc một thành viên còn nợ tiền chia (Splitwise).
String debtReminderMessage({
  required String name,
  required int amount,
  required String groupName,
}) =>
    'Nhắc $name: bạn còn nợ ${formatMoney(amount)} trong nhóm "$groupName" '
    '(chia tiền). Khi nào tiện chuyển giúp nhé!';

/// Nhắc một thành viên đóng thêm cho đủ phần công bằng của quỹ.
String contributionReminderMessage({
  required String name,
  required int amount,
  required String groupName,
  String? goalName,
}) {
  final goal = (goalName != null && goalName.isNotEmpty)
      ? ' để đạt mục tiêu "$goalName"'
      : '';
  return 'Nhắc $name: quỹ "$groupName" còn cần bạn đóng thêm khoảng '
      '${formatMoney(amount)}$goal.';
}
