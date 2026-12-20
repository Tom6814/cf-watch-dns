import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStore {
  static const _key = 'cloudflare_api_token';
  static const _storage = FlutterSecureStorage(aOptions: AndroidOptions());

  Future<String?> read() => _storage.read(key: _key);

  Future<void> save(String token) =>
      _storage.write(key: _key, value: token.trim());

  Future<void> clear() => _storage.delete(key: _key);
}
