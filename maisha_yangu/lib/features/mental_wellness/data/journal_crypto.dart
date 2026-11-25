import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Narrow seam over secure key storage so [JournalCrypto] is unit-testable
/// without a real Keystore/Keychain plugin channel.
abstract class SecretKeyStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

class FlutterSecretKeyStore implements SecretKeyStore {
  const FlutterSecretKeyStore();
  final _storage = const FlutterSecureStorage();

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);
}

/// §10/§16.3 #4: "Journal data is end-to-end encrypted client-side; the
/// server never holds plaintext." AES-256-GCM with a random key held only
/// in platform secure storage (Keystore/Keychain) — same pattern as the
/// SQLCipher passphrase in core/database/app_database.dart, a separate key
/// so a leak of one never exposes the other.
class JournalCrypto {
  JournalCrypto({SecretKeyStore? storage}) : _storage = storage ?? const FlutterSecretKeyStore();

  final SecretKeyStore _storage;
  static const _keyStorageKey = 'journal_encryption_key';
  final _algorithm = AesGcm.with256bits();

  SecretKey? _cachedKey;

  Future<SecretKey> _getOrCreateKey() async {
    if (_cachedKey != null) return _cachedKey!;
    final stored = await _storage.read(_keyStorageKey);
    if (stored != null) {
      _cachedKey = SecretKey(base64Decode(stored));
      return _cachedKey!;
    }
    final newKey = await _algorithm.newSecretKey();
    final keyBytes = await newKey.extractBytes();
    await _storage.write(_keyStorageKey, base64Encode(keyBytes));
    _cachedKey = newKey;
    return newKey;
  }

  /// Returns base64 ciphertext and base64 nonce, the only two fields the
  /// server ever sees for a journal entry.
  Future<({String ciphertext, String nonce})> encrypt(String plaintext) async {
    final key = await _getOrCreateKey();
    final nonce = _algorithm.newNonce();
    final box = await _algorithm.encrypt(utf8.encode(plaintext), secretKey: key, nonce: nonce);
    // Mac is appended to the ciphertext so decrypt only needs these two
    // fields back — nothing else to persist or lose track of.
    final combined = box.cipherText + box.mac.bytes;
    return (ciphertext: base64Encode(combined), nonce: base64Encode(nonce));
  }

  Future<String> decrypt({required String ciphertext, required String nonce}) async {
    final key = await _getOrCreateKey();
    final combined = base64Decode(ciphertext);
    final macStart = combined.length - 16; // AES-GCM mac is always 16 bytes
    final box = SecretBox(
      combined.sublist(0, macStart),
      nonce: base64Decode(nonce),
      mac: Mac(combined.sublist(macStart)),
    );
    final clear = await _algorithm.decrypt(box, secretKey: key);
    return utf8.decode(clear);
  }
}
