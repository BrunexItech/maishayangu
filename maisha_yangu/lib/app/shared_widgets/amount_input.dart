import 'package:flutter/material.dart';

/// §3 reusable component: a KSh amount field. Always returns integer minor
/// units (cents) — §5 convention, never a double — via [minorUnits].
class AmountInput extends StatelessWidget {
  const AmountInput({super.key, required this.controller, this.label = 'Amount'});

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        prefixText: 'KSh ',
      ),
    );
  }
}

/// Parses a KSh text field's value into integer minor units (cents).
/// Returns null for anything that isn't a valid positive amount, so the
/// caller can show its own plain-language validation message.
int? parseAmountMinor(String text) {
  final cleaned = text.trim().replaceAll(',', '');
  if (cleaned.isEmpty) return null;
  final value = double.tryParse(cleaned);
  if (value == null || value <= 0) return null;
  return (value * 100).round();
}

String formatMinorAsKsh(int amountMinor) {
  final shillings = amountMinor / 100;
  return 'KSh ${shillings.toStringAsFixed(shillings.truncateToDouble() == shillings ? 0 : 2)}';
}
