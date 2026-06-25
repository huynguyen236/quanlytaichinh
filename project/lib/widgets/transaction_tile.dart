import 'package:flutter/material.dart';

import '../models/transaction.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Icon đại diện cho danh mục.
IconData categoryIcon(String category) {
  switch (category) {
    case 'Đóng quỹ':
      return Icons.savings;
    case 'Hoàn tiền':
      return Icons.replay;
    case 'Ăn uống':
      return Icons.restaurant;
    case 'Xăng xe':
      return Icons.local_gas_station;
    case 'Khách sạn':
      return Icons.hotel;
    case 'Vé tham quan':
      return Icons.confirmation_number;
    case 'Mua sắm':
      return Icons.shopping_bag;
    default:
      return Icons.payments;
  }
}

/// Một dòng giao dịch: người thực hiện · danh mục · số tiền · ngày.
class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.tx,
    required this.byName,
    this.onTap,
  });

  final GroupTransaction tx;
  final String byName;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = tx.isIncome ? scheme.income : scheme.expense;
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.15),
        child: Icon(categoryIcon(tx.category), color: color),
      ),
      title: Text(tx.category),
      subtitle: Text('$byName · ${formatDate(tx.date)}'),
      trailing: Text(
        '${tx.isIncome ? '+' : '-'}${formatMoney(tx.amount)}',
        style: TextStyle(color: color, fontWeight: FontWeight.bold),
      ),
    );
  }
}
