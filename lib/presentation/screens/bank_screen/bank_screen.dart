import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:my_little_town/app/app_theme.dart';
import 'package:my_little_town/features/economy/economy.dart';

/// Functional Town Bank screen for depositing, withdrawing, and reviewing
/// wallet and savings balances safely.
class BankScreen extends StatefulWidget {
  const BankScreen({
    super.key,
    required this.economy,
    required this.bankCoinsProvider,
    required this.transactionsProvider,
    required this.onDeposit,
    required this.onWithdraw,
    required this.onClose,
  });

  final EconomyFeature economy;
  final int Function() bankCoinsProvider;
  final List<String> Function() transactionsProvider;
  final ({bool success, String message}) Function(int amount) onDeposit;
  final ({bool success, String message}) Function(int amount) onWithdraw;
  final VoidCallback onClose;

  @override
  State<BankScreen> createState() => _BankScreenState();
}

class _BankScreenState extends State<BankScreen> {
  final TextEditingController _amountController = TextEditingController(
    text: '50',
  );
  bool _processing = false;
  String? _status;
  bool _statusError = false;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  int? _parsedAmount() {
    final text = _amountController.text.trim();
    if (text.isEmpty) return null;
    final val = int.tryParse(text);
    if (val == null || val <= 0) return null;
    return val;
  }

  void _runDeposit(int? amount) {
    if (_processing) return;
    if (amount == null || amount <= 0) {
      setState(() {
        _status = 'Enter a positive whole number.';
        _statusError = true;
      });
      return;
    }
    _processing = true;
    try {
      final res = widget.onDeposit(amount);
      setState(() {
        _status = res.message;
        _statusError = !res.success;
      });
    } finally {
      _processing = false;
    }
  }

  void _runWithdraw(int? amount) {
    if (_processing) return;
    if (amount == null || amount <= 0) {
      setState(() {
        _status = 'Enter a positive whole number.';
        _statusError = true;
      });
      return;
    }
    _processing = true;
    try {
      final res = widget.onWithdraw(amount);
      setState(() {
        _status = res.message;
        _statusError = !res.success;
      });
    } finally {
      _processing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallet = widget.economy.coins;
    final savings = widget.bankCoinsProvider();
    final history = widget.transactionsProvider();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Town Bank'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: widget.onClose,
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: AppTheme.cozyCard(radius: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: Color(0xFF3E5266),
                        child: Icon(
                          Icons.account_balance,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Teller Tariq • Homestead Vault',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: CozyPalette.inkDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _balanceTile(
                          label: 'Wallet',
                          amount: wallet,
                          color: CozyPalette.honeyGold,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _balanceTile(
                          label: 'Savings Vault',
                          amount: savings,
                          color: CozyPalette.forestGreen,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (_status != null) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: AppTheme.cozyCard(radius: 10),
                child: Text(
                  _status!,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: _statusError
                        ? CozyPalette.terracotta
                        : CozyPalette.forestGreen,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Container(
              padding: const EdgeInsets.all(14),
              decoration: AppTheme.cozyCard(radius: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Transfer Coins',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: CozyPalette.inkDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Amount (coins)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final preset in const <int>[10, 50, 100])
                        ActionChip(
                          label: Text('$preset c'),
                          onPressed: () {
                            _amountController.text = '$preset';
                          },
                        ),
                      ActionChip(
                        label: Text('All Wallet ($wallet c)'),
                        onPressed: wallet > 0
                            ? () => _amountController.text = '$wallet'
                            : null,
                      ),
                      ActionChip(
                        label: Text('All Savings ($savings c)'),
                        onPressed: savings > 0
                            ? () => _amountController.text = '$savings'
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _runDeposit(_parsedAmount()),
                          icon: const Icon(Icons.arrow_downward, size: 18),
                          label: const Text('Deposit'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _runWithdraw(_parsedAmount()),
                          icon: const Icon(Icons.arrow_upward, size: 18),
                          label: const Text('Withdraw'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: AppTheme.cozyCard(radius: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Recent Bank Ledger',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: CozyPalette.inkDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (history.isEmpty)
                    const Text(
                      'No transfers recorded yet today.',
                      style: TextStyle(
                        fontSize: 12,
                        color: CozyPalette.inkMuted,
                      ),
                    )
                  else
                    for (final entry in history.take(6))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Text(
                          '• $entry',
                          style: const TextStyle(
                            fontSize: 12,
                            color: CozyPalette.inkDark,
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _balanceTile({
    required String label,
    required int amount,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: CozyPalette.warmSand.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: CozyPalette.sandBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11.5, color: CozyPalette.inkMuted),
          ),
          const SizedBox(height: 2),
          Text(
            '$amount c',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
