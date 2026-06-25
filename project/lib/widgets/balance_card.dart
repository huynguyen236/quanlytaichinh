import 'package:flutter/material.dart';

import '../utils/formatters.dart';

/// Thẻ hiển thị số dư quỹ nổi bật (gradient).
class BalanceCard extends StatelessWidget {
  const BalanceCard({super.key, required this.balance, this.groupName});

  final int balance;
  final String? groupName;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primary, scheme.tertiary],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.account_balance_wallet, color: scheme.onPrimary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Số dư quỹ${groupName != null ? ' · $groupName' : ''}',
                style: TextStyle(color: scheme.onPrimary.withValues(alpha: 0.9)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            formatMoney(balance),
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  color: scheme.onPrimary,
                  fontWeight: FontWeight.bold,
                ),
          ),
        ],
      ),
    );
  }
}
