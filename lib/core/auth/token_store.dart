import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// A vállalkozó / munkatárs API-tokenjének tárolása Keychain-ben / Keystore-ban.
class TokenStore {
  TokenStore([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _key = 'staff_token';

  Future<String?> read() => _storage.read(key: _key);
  Future<void> write(String token) => _storage.write(key: _key, value: token);
  Future<void> clear() => _storage.delete(key: _key);
}
