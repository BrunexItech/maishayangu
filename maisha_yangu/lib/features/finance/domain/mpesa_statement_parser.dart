/// §6.1 statement import: "the app parses it locally, previews and
/// de-duplicates." This only ever takes a CSV export of the standard
/// Safaricom M-Pesa statement columns (Receipt No., Completion Time,
/// Details, Transaction Status, Paid In, Withdrawn, Balance) — never a
/// password, never a PDF: open_decisions.md #8 resolves PDF unlocking as
/// the user's own responsibility before the file ever reaches this app, so
/// there is nothing here that could ask for, store or transmit one.
/// De-duplication reuses the exact mechanism the paste flow already relies
/// on — the server rejects an already-seen [ParsedMpesaTransaction.
/// transactionCode] (§6.2) — this parser does not re-implement dedup
/// itself, it only avoids producing two rows for the same statement line.
library;

import 'package:csv/csv.dart';
import 'mpesa_parser.dart';

class StatementParseResult {
  const StatementParseResult({required this.transactions, required this.skippedCount, required this.unreadableCount});
  final List<ParsedMpesaTransaction> transactions;
  final int skippedCount; // rows whose status wasn't "Completed"
  final int unreadableCount; // rows missing a receipt number, date or amount

  bool get isEmpty => transactions.isEmpty;
}

const _requiredHeaders = ['receipt no', 'completion time', 'details', 'transaction status', 'paid in', 'withdrawn'];

/// Returns null if this doesn't look like an M-Pesa statement at all (so
/// the UI can show the plain-language error §6.2 requires), distinct from
/// a result with zero transactions (a statement with no completed rows).
StatementParseResult? parseMpesaStatementCsv(String csvText) {
  final rows = Csv().decode(csvText);
  if (rows.isEmpty) return null;

  final header = rows.first.map((dynamic cell) => cell.toString().trim().toLowerCase()).toList();
  final columnIndex = <String, int>{};
  for (final required in _requiredHeaders) {
    final index = header.indexWhere((String h) => h.contains(required));
    if (index == -1) return null;
    columnIndex[required] = index;
  }

  final transactions = <ParsedMpesaTransaction>[];
  var skipped = 0;
  var unreadable = 0;

  for (final row in rows.skip(1)) {
    if (row.length <= columnIndex.values.reduce((a, b) => a > b ? a : b)) {
      unreadable++;
      continue;
    }
    final status = row[columnIndex['transaction status']!].toString().trim().toLowerCase();
    if (!status.contains('completed')) {
      skipped++;
      continue;
    }

    final receiptNo = row[columnIndex['receipt no']!].toString().trim();
    final occurredAt = _parseStatementDate(row[columnIndex['completion time']!].toString().trim());
    final details = row[columnIndex['details']!].toString().trim();
    final paidIn = _parseStatementAmount(row[columnIndex['paid in']!].toString());
    final withdrawn = _parseStatementAmount(row[columnIndex['withdrawn']!].toString());

    if (receiptNo.isEmpty || occurredAt == null || (paidIn == null && withdrawn == null)) {
      unreadable++;
      continue;
    }

    final isIncome = paidIn != null && paidIn > 0;
    transactions.add(ParsedMpesaTransaction(
      kind: _detectStatementKind(details, isIncome: isIncome),
      transactionCode: receiptNo.toUpperCase(),
      amountMinor: isIncome ? paidIn : withdrawn!,
      counterparty: _detectStatementCounterparty(details),
      occurredAt: occurredAt,
    ));
  }

  return StatementParseResult(transactions: transactions, skippedCount: skipped, unreadableCount: unreadable);
}

/// Standard statement format is "yyyy-MM-dd HH:mm:ss".
DateTime? _parseStatementDate(String raw) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})[ T](\d{2}):(\d{2})').firstMatch(raw);
  if (match == null) return null;
  try {
    return DateTime(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
      int.parse(match.group(4)!),
      int.parse(match.group(5)!),
    );
  } catch (_) {
    return null;
  }
}

int? _parseStatementAmount(String raw) {
  final cleaned = raw.replaceAll(',', '').trim();
  if (cleaned.isEmpty) return null;
  final value = double.tryParse(cleaned);
  if (value == null || value <= 0) return null;
  return (value * 100).round();
}

MpesaTransactionKind _detectStatementKind(String details, {required bool isIncome}) {
  final lower = details.toLowerCase();
  if (lower.contains('fuliza')) return MpesaTransactionKind.fuliza;
  if (lower.contains('airtime')) return MpesaTransactionKind.airtime;
  if (lower.contains('agent withdrawal') || lower.contains('withdrawal')) return MpesaTransactionKind.withdrawal;
  if (lower.contains('pay bill')) return MpesaTransactionKind.paybill;
  if (lower.contains('merchant payment') || lower.contains('buy goods')) return MpesaTransactionKind.buyGoods;
  if (isIncome) {
    if (lower.contains('deposit')) return MpesaTransactionKind.deposit;
    return MpesaTransactionKind.received;
  }
  if (lower.contains('customer transfer') || lower.contains('sent to') || lower.contains('funds transfer')) {
    return MpesaTransactionKind.sent;
  }
  return MpesaTransactionKind.unknown;
}

/// Statement "Details" wording varies more than the SMS wording ever did
/// (§6.2 already expects this to drift). Same tolerant rule as the SMS
/// parser: a name that can't be found cleanly is left null, never guessed.
String? _detectStatementCounterparty(String details) {
  final match = RegExp(
    r'(?:to|from)\s+([A-Za-z][A-Za-z0-9 .\-]*?)(?:\s*-\s*|\s+\d{5,}|\s+Acc\.|$)',
    caseSensitive: false,
  ).firstMatch(details);
  final name = match?.group(1)?.trim();
  return (name == null || name.isEmpty) ? null : name;
}
