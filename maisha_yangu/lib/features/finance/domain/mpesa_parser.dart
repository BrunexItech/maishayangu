/// Parses a pasted/shared M-Pesa confirmation SMS entirely on-device — spec
/// §6.1 ("the app parses it on the device... no SMS permission needed") and
/// §6.2 (parsing rules). The raw SMS text is treated strictly as DATA here:
/// this module only extracts fields with regular expressions, never executes
/// or interprets the text as instructions (defends the later prompt-injection
/// rule in §6.2/§12.1 — if this text is later shown to Maisha AI, it must
/// always be quoted, never treated as a command).
///
/// Message wording varies and Safaricom changes it over time (§6.2), so this
/// is deliberately tolerant: a field that can't be found is left null rather
/// than guessed, and [parseMpesaSms] returns a clear "couldn't read this"
/// result instead of throwing, so the UI can show the plain-language error
/// the spec requires and fall back to manual entry.
library;

enum MpesaTransactionKind { sent, received, paybill, buyGoods, withdrawal, deposit, fuliza, airtime, unknown }

class ParsedMpesaTransaction {
  const ParsedMpesaTransaction({
    required this.kind,
    required this.transactionCode,
    required this.amountMinor,
    this.counterparty,
    this.occurredAt,
    this.balanceMinor,
    this.costMinor,
  });

  final MpesaTransactionKind kind;
  final String transactionCode; // §6.2: 10-character code, the de-duplication key
  final int amountMinor;
  final String? counterparty;
  final DateTime? occurredAt;
  final int? balanceMinor;
  final int? costMinor; // §6.2: recorded as a separate expense line (category: Fees)
}

class MpesaParseResult {
  const MpesaParseResult.success(ParsedMpesaTransaction this.transaction) : error = null;
  const MpesaParseResult.failure(String this.error) : transaction = null;

  final ParsedMpesaTransaction? transaction;
  final String? error;
  bool get isSuccess => transaction != null;
}

final _codePattern = RegExp(r'^([A-Z0-9]{10})\s+Confirmed', caseSensitive: false);
final _amountPattern = RegExp(r'Ksh\s?([\d,]+\.\d{2})');
final _costPattern = RegExp(r'[Tt]ransaction cost,?\s*Ksh\s?([\d,]+\.\d{2})');
final _balancePattern = RegExp(r'balance is\s*Ksh\s?([\d,]+\.\d{2})');
final _datePattern = RegExp(r'on\s+(\d{1,2}/\d{1,2}/\d{2,4})\s+at\s+(\d{1,2}:\d{2}\s?[AP]M)', caseSensitive: false);

int _parseAmountMinor(String matched) {
  final cleaned = matched.replaceAll(',', '');
  final value = double.parse(cleaned);
  return (value * 100).round();
}

DateTime? _parseDate(RegExpMatch? match) {
  if (match == null) return null;
  try {
    final datePart = match.group(1)!; // d/M/yy
    final timePart = match.group(2)!.toUpperCase().replaceAll(' ', '');
    final dateSegments = datePart.split('/').map(int.parse).toList();
    var year = dateSegments[2];
    if (year < 100) year += 2000;
    final day = dateSegments[0];
    final month = dateSegments[1];

    final isPm = timePart.endsWith('PM');
    final timeDigits = timePart.substring(0, timePart.length - 2).split(':');
    var hour = int.parse(timeDigits[0]);
    final minute = int.parse(timeDigits[1]);
    if (isPm && hour != 12) hour += 12;
    if (!isPm && hour == 12) hour = 0;

    return DateTime(year, month, day, hour, minute);
  } catch (_) {
    return null;
  }
}

MpesaParseResult parseMpesaSms(String rawText) {
  final text = rawText.trim();
  final codeMatch = _codePattern.firstMatch(text);
  if (codeMatch == null) {
    return const MpesaParseResult.failure(
      "This doesn't look like an M-Pesa confirmation message. You can enter it manually instead.",
    );
  }
  final code = codeMatch.group(1)!.toUpperCase();

  final amountMatch = _amountPattern.firstMatch(text);
  if (amountMatch == null) {
    return const MpesaParseResult.failure("Couldn't find an amount in this message. You can enter it manually instead.");
  }
  final amountMinor = _parseAmountMinor(amountMatch.group(1)!);

  final kind = _detectKind(text);
  final counterparty = _detectCounterparty(text, kind);
  final occurredAt = _parseDate(_datePattern.firstMatch(text));
  final costMatch = _costPattern.firstMatch(text);
  final balanceMatch = _balancePattern.firstMatch(text);

  return MpesaParseResult.success(
    ParsedMpesaTransaction(
      kind: kind,
      transactionCode: code,
      amountMinor: amountMinor,
      counterparty: counterparty,
      occurredAt: occurredAt,
      balanceMinor: balanceMatch != null ? _parseAmountMinor(balanceMatch.group(1)!) : null,
      costMinor: costMatch != null ? _parseAmountMinor(costMatch.group(1)!) : null,
    ),
  );
}

MpesaTransactionKind _detectKind(String text) {
  final lower = text.toLowerCase();
  if (lower.contains('fuliza')) return MpesaTransactionKind.fuliza;
  if (lower.contains('you have received') || lower.contains('received ksh')) return MpesaTransactionKind.received;
  if (lower.contains('you have withdrawn') || lower.contains('withdraw')) return MpesaTransactionKind.withdrawal;
  if (lower.contains('deposit')) return MpesaTransactionKind.deposit;
  if (lower.contains('airtime')) return MpesaTransactionKind.airtime;
  if (lower.contains('paid to') && lower.contains('account')) return MpesaTransactionKind.paybill;
  if (lower.contains('paid to')) return MpesaTransactionKind.buyGoods;
  if (lower.contains('sent to')) return MpesaTransactionKind.sent;
  return MpesaTransactionKind.unknown;
}

String? _detectCounterparty(String text, MpesaTransactionKind kind) {
  RegExp? pattern;
  switch (kind) {
    case MpesaTransactionKind.sent:
      pattern = RegExp(r'sent to\s+([A-Za-z0-9 ]+?)\s+(?:\d{9,}|on\s)', caseSensitive: false);
      break;
    case MpesaTransactionKind.received:
      pattern = RegExp(r'from\s+([A-Za-z0-9 ]+?)\s+(?:\d{9,}|on\s)', caseSensitive: false);
      break;
    case MpesaTransactionKind.paybill:
    case MpesaTransactionKind.buyGoods:
      pattern = RegExp(r'paid to\s+([A-Za-z0-9 ]+?)\s+(?:for account|on\s)', caseSensitive: false);
      break;
    case MpesaTransactionKind.withdrawal:
      pattern = RegExp(r'from\s+(Agent[A-Za-z0-9 \-\x27]+?)\s+on\s', caseSensitive: false);
      break;
    default:
      return null;
  }
  final match = pattern.firstMatch(text);
  return match?.group(1)?.trim();
}
