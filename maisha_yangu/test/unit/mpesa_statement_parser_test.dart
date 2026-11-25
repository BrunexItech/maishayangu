import 'package:flutter_test/flutter_test.dart';
import 'package:maisha_yangu/features/finance/domain/mpesa_parser.dart';
import 'package:maisha_yangu/features/finance/domain/mpesa_statement_parser.dart';

// Every statement row below is SYNTHETIC — fabricated for this test,
// matching the standard Safaricom M-Pesa statement CSV columns but using
// fake names, numbers and receipt codes. Never commit a real statement
// export (§16.1 rule 7).
void main() {
  group('§6.1/§6.2 M-Pesa statement CSV import', () {
    const header = 'Receipt No.,Completion Time,Details,Transaction Status,Paid In,Withdrawn,Balance';

    test('parses a received-money row as income with no counterparty guessing failure', () {
      const csv = '$header\n'
          'QGH1AAAA11,2026-11-20 09:15:00,Funds received from JANE WANJIRU 0711222333,Completed,500.00,,1500.00';
      final result = parseMpesaStatementCsv(csv)!;
      expect(result.transactions, hasLength(1));
      final tx = result.transactions.first;
      expect(tx.transactionCode, 'QGH1AAAA11');
      expect(tx.kind, MpesaTransactionKind.received);
      expect(tx.amountMinor, 50000);
      expect(tx.counterparty, 'JANE WANJIRU');
      expect(tx.occurredAt, DateTime(2026, 11, 20, 9, 15));
    });

    test('parses a pay bill withdrawal row', () {
      const csv = '$header\n'
          'QGH2BBBB22,2026-11-21 14:00:00,Pay Bill to KPLC PREPAID - Acc. No. 999888,Completed,,250.00,1250.00';
      final result = parseMpesaStatementCsv(csv)!;
      final tx = result.transactions.first;
      expect(tx.kind, MpesaTransactionKind.paybill);
      expect(tx.amountMinor, 25000);
      expect(tx.counterparty, 'KPLC PREPAID');
    });

    test('skips rows whose transaction status is not Completed', () {
      const csv = '$header\n'
          'QGH3CCCC33,2026-11-22 08:00:00,Customer Transfer to SOME ONE,Failed,,100.00,1150.00\n'
          'QGH4DDDD44,2026-11-22 09:00:00,Customer Transfer to ANOTHER ONE,Completed,,100.00,1050.00';
      final result = parseMpesaStatementCsv(csv)!;
      expect(result.transactions, hasLength(1));
      expect(result.skippedCount, 1);
      expect(result.transactions.first.transactionCode, 'QGH4DDDD44');
    });

    test('counts rows missing both Paid In and Withdrawn as unreadable instead of guessing a direction', () {
      const csv = '$header\n'
          'QGH5EEEE55,2026-11-23 10:00:00,Something unusual,Completed,,,900.00';
      final result = parseMpesaStatementCsv(csv)!;
      expect(result.transactions, isEmpty);
      expect(result.unreadableCount, 1);
    });

    test('returns null for a file that does not have the expected statement columns at all', () {
      const csv = 'Name,Amount\nJohn,500';
      expect(parseMpesaStatementCsv(csv), isNull);
    });

    test('handles a quoted Details field that itself contains a comma', () {
      const csv = '$header\n'
          'QGH6FFFF66,2026-11-24 11:00:00,"Merchant Payment, Online to SAFARICOM DATA",Completed,,50.00,850.00';
      final result = parseMpesaStatementCsv(csv)!;
      expect(result.transactions, hasLength(1));
      expect(result.transactions.first.kind, MpesaTransactionKind.buyGoods);
      expect(result.transactions.first.amountMinor, 5000);
    });
  });
}
