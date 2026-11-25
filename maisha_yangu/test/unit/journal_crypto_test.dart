import 'package:flutter_test/flutter_test.dart';
import 'package:maisha_yangu/features/mental_wellness/data/journal_crypto.dart';

class _InMemorySecretKeyStore implements SecretKeyStore {
  final Map<String, String> _values = {};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;
}

void main() {
  group('JournalCrypto (§10/§16.3 #4: server never holds plaintext)', () {
    test('decrypts exactly what was encrypted', () async {
      final crypto = JournalCrypto(storage: _InMemorySecretKeyStore());
      final encrypted = await crypto.encrypt('Leo nilijisikia vizuri.');
      final decrypted = await crypto.decrypt(ciphertext: encrypted.ciphertext, nonce: encrypted.nonce);
      expect(decrypted, 'Leo nilijisikia vizuri.');
    });

    test('reuses the same key across calls, generating it only once', () async {
      final store = _InMemorySecretKeyStore();
      final crypto = JournalCrypto(storage: store);
      await crypto.encrypt('first entry');
      final keyAfterFirst = await store.read('journal_encryption_key');
      await crypto.encrypt('second entry');
      final keyAfterSecond = await store.read('journal_encryption_key');
      expect(keyAfterFirst, isNotNull);
      expect(keyAfterSecond, keyAfterFirst);
    });

    test('a different instance sharing the same backing store decrypts entries from the first', () async {
      final store = _InMemorySecretKeyStore();
      final writer = JournalCrypto(storage: store);
      final encrypted = await writer.encrypt('persisted across app restarts');

      final reader = JournalCrypto(storage: store);
      final decrypted = await reader.decrypt(ciphertext: encrypted.ciphertext, nonce: encrypted.nonce);
      expect(decrypted, 'persisted across app restarts');
    });

    test('ciphertext never contains the plaintext', () async {
      final crypto = JournalCrypto(storage: _InMemorySecretKeyStore());
      const secret = 'a very specific sentence nobody should see in transit';
      final encrypted = await crypto.encrypt(secret);
      expect(encrypted.ciphertext.contains(secret), isFalse);
    });

    test('tampering with the ciphertext fails to decrypt instead of returning garbled text', () async {
      final crypto = JournalCrypto(storage: _InMemorySecretKeyStore());
      final encrypted = await crypto.encrypt('original');
      final tampered = '${encrypted.ciphertext.substring(0, encrypted.ciphertext.length - 4)}abcd';
      await expectLater(
        crypto.decrypt(ciphertext: tampered, nonce: encrypted.nonce),
        throwsA(anything),
      );
    });
  });
}
