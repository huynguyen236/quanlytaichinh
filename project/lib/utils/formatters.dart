import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

final _currency = NumberFormat.currency(locale: 'vi_VN', symbol: '₫', decimalDigits: 0);
final _decimal = NumberFormat.decimalPattern('vi_VN');
final _date = DateFormat('dd/MM/yyyy', 'vi_VN');
final _dateTime = DateFormat('dd/MM/yyyy HH:mm', 'vi_VN');

/// Số tiền có dấu (Thu +, Chi -). [signed] để thêm dấu.
String formatMoney(int amount) => _currency.format(amount);

String formatPlain(num value) => _decimal.format(value);

String formatDate(DateTime d) => _date.format(d);

String formatDateTime(DateTime d) => _dateTime.format(d);

/// Bóc số nguyên đồng từ chuỗi đã format.
int parseMoney(String text) {
  final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
  return digits.isEmpty ? 0 : int.parse(digits);
}

/// Input formatter chèn dấu phân tách nghìn khi gõ.
class ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue();
    final formatted = formatPlain(int.parse(digits));
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
