import 'package:flutter_test/flutter_test.dart';
import 'package:maisha_yangu/features/finance/domain/mpesa_parser.dart';

// Every message below is SYNTHETIC — fabricated for this test, matching
// Safaricom's public message shape but using fake names, numbers and codes.
// Never commit a real M-Pesa message, name or phone number (§16.1 rule 7).
void main() {
  group('§6.2 parsing rules', () {
    test('parses a "sent to" message with the 10-character code as the dedup key', () {
      const sms =
          'QGH7AB12CD Confirmed. Ksh500.00 sent to JOHN KAMAU 0712345678 on 24/11/26 at 10:30 AM. '
          'New M-PESA balance is Ksh1,234.00. Transaction cost, Ksh0.00.';
      final result = parseMpesaSms(sms);
      expect(result.isSuccess, isTrue);
      final tx = result.transaction!;
      expect(tx.transactionCode, 'QGH7AB12CD');
      expect(tx.kind, MpesaTransactionKind.sent);
      expect(tx.amountMinor, 50000);
      expect(tx.counterparty, 'JOHN KAMAU');
      expect(tx.balanceMinor, 123400);
      expect(tx.costMinor, 0);
      expect(tx.occurredAt, DateTime(2026, 11, 24, 10, 30));
    });

    test('parses a "received from" message', () {
      const sms =
          'QGH7XY99ZZ Confirmed.You have received Ksh1,000.00 from JANE MWANGI 0722334455 on 24/11/26 '
          'at 9:15 AM. New M-PESA balance is Ksh2,500.00.';
      final result = parseMpesaSms(sms);
      expect(result.isSuccess, isTrue);
      expect(result.transaction!.kind, MpesaTransactionKind.received);
      expect(result.transaction!.amountMinor, 100000);
      expect(result.transaction!.counterparty, 'JANE MWANGI');
    });

    test('parses a paybill payment and detects the paybill kind (not buy-goods)', () {
      const sms =
          'QGH7PB55LL Confirmed. Ksh2,500.00 paid to KPLC PREPAID for account 12345678 on 24/11/26 '
          'at 11:00 AM. New M-PESA balance is Ksh500.00. Transaction cost, Ksh25.00.';
      final result = parseMpesaSms(sms);
      expect(result.isSuccess, isTrue);
      expect(result.transaction!.kind, MpesaTransactionKind.paybill);
      expect(result.transaction!.counterparty, 'KPLC PREPAID');
      expect(result.transaction!.costMinor, 2500);
    });

    test('parses a buy-goods (till) payment', () {
      const sms =
          'QGH7TL22NN Confirmed. Ksh350.00 paid to SUNRISE SUPERMARKET on 24/11/26 at 2:00 PM. '
          'New M-PESA balance is Ksh150.00. Transaction cost, Ksh0.00.';
      final result = parseMpesaSms(sms);
      expect(result.isSuccess, isTrue);
      expect(result.transaction!.kind, MpesaTransactionKind.buyGoods);
      expect(result.transaction!.counterparty, 'SUNRISE SUPERMARKET');
    });

    test('parses a withdrawal and records the agent fee', () {
      const sms =
          "QGH7WD44MM Confirmed. You have withdrawn Ksh2,000.00 from Agent 123456 - TEST AGENT SHOP on "
          '24/11/26 at 3:00 PM. New M-PESA balance is Ksh0.00. Transaction cost, Ksh28.00.';
      final result = parseMpesaSms(sms);
      expect(result.isSuccess, isTrue);
      expect(result.transaction!.kind, MpesaTransactionKind.withdrawal);
      expect(result.transaction!.costMinor, 2800);
    });

    test('detects a Fuliza message by keyword even with unusual wording', () {
      const sms = 'QGH7FZ77PP Confirmed. Ksh500.00 sent to TEST SHOP 0700000000 on 24/11/26 at 1:00 PM '
          'using Fuliza M-PESA. New M-PESA balance is Ksh0.00.';
      final result = parseMpesaSms(sms);
      expect(result.isSuccess, isTrue);
      expect(result.transaction!.kind, MpesaTransactionKind.fuliza);
    });

    test('fails gracefully with a plain-language error on unrecognised text, never throwing', () {
      final result = parseMpesaSms('Hey, are we still meeting at 5pm today?');
      expect(result.isSuccess, isFalse);
      expect(result.error, isNotNull);
      expect(() => parseMpesaSms('garbage'), returnsNormally);
    });

    test('fails gracefully when the code is present but the amount is missing', () {
      final result = parseMpesaSms('QGH7NOAMT1 Confirmed. Something happened on 24/11/26 at 1:00 PM.');
      expect(result.isSuccess, isFalse);
      expect(result.error, contains('amount'));
    });

    test('never crashes on malformed or empty input', () {
      expect(() => parseMpesaSms(''), returnsNormally);
      expect(() => parseMpesaSms('   '), returnsNormally);
      expect(parseMpesaSms('').isSuccess, isFalse);
    });
  });
}
