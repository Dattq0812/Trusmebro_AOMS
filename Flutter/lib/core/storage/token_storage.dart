import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  static const _storage = FlutterSecureStorage();

  static const _tokenKey = 'aoms_access_token';
  static const _baseUrlKey = 'aoms_api_base_url';

  Future<void> saveToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  Future<String?> getToken() async {
    return _storage.read(key: _tokenKey);
  }

  Future<void> deleteToken() async {
    await _storage.delete(key: _tokenKey);
  }

  Future<void> saveBaseUrl(String url) async {
    await _storage.write(key: _baseUrlKey, value: url);
  }

  Future<String?> getBaseUrl() async {
    return _storage.read(key: _baseUrlKey);
  }

  Future<void> deleteBaseUrl() async {
    await _storage.delete(key: _baseUrlKey);
  }
}
