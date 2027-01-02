import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:flutter_apt/core/config/api_config.dart';

class TokenStorage {
  static const _storage = FlutterSecureStorage();

  static const _tokenKey = 'aoms_access_token';
  static const _tokenServerKey = 'aoms_access_token_server_url';
  static const _baseUrlKey = 'aoms_api_base_url';
  static const _themeModeKey = 'aoms_theme_mode';
  static const _uiScaleKey = 'aoms_ui_scale';
  static const _bookingsKeyPrefix = 'aoms_facility_bookings_';

  /// Builds a collision-free cache key scoped to both normalized server URL
  /// and user ID so switching backend environments never bleeds cached records.
  static String scopedBookingsKey(String baseUrl, int userId) {
    final normalized = ApiConfig.normalizeBaseUrl(baseUrl).toLowerCase();
    final encoded = base64UrlEncode(utf8.encode(normalized)).replaceAll('=', '');
    return '$_bookingsKeyPrefix${encoded}_u_$userId';
  }

  Future<void> saveToken(String token, {String? serverUrl}) async {
    await _storage.write(key: _tokenKey, value: token);
    if (serverUrl != null && serverUrl.trim().isNotEmpty) {
      await _storage.write(
        key: _tokenServerKey,
        value: ApiConfig.normalizeBaseUrl(serverUrl),
      );
    } else {
      await _storage.delete(key: _tokenServerKey);
    }
  }

  Future<String?> getToken({String? expectedServerUrl}) async {
    final token = await _storage.read(key: _tokenKey);
    if (token == null || token.isEmpty) return null;

    if (expectedServerUrl != null && expectedServerUrl.trim().isNotEmpty) {
      final boundServer = await _storage.read(key: _tokenServerKey);
      if (boundServer != null && boundServer.trim().isNotEmpty) {
        final expected = ApiConfig.normalizeBaseUrl(expectedServerUrl);
        if (ApiConfig.normalizeBaseUrl(boundServer) != expected) {
          return null;
        }
      }
    }
    return token;
  }

  Future<String?> getTokenServerUrl() async {
    return _storage.read(key: _tokenServerKey);
  }

  Future<void> deleteToken() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _tokenServerKey);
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

  Future<void> saveThemeMode(String mode) async {
    await _storage.write(key: _themeModeKey, value: mode);
  }

  Future<String?> getThemeMode() async {
    return _storage.read(key: _themeModeKey);
  }

  Future<void> saveUiScale(String? scale) async {
    if (scale == null || scale.isEmpty) {
      await _storage.delete(key: _uiScaleKey);
    } else {
      await _storage.write(key: _uiScaleKey, value: scale);
    }
  }

  Future<String?> getUiScale() async {
    return _storage.read(key: _uiScaleKey);
  }

  Future<void> saveFacilityBookingsJson({
    required String baseUrl,
    required int userId,
    required String jsonPayload,
  }) async {
    await _storage.write(
      key: scopedBookingsKey(baseUrl, userId),
      value: jsonPayload,
    );
  }

  Future<String?> getFacilityBookingsJson({
    required String baseUrl,
    required int userId,
  }) async {
    return _storage.read(key: scopedBookingsKey(baseUrl, userId));
  }
}
