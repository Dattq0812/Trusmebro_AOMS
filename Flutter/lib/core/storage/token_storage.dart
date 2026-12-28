import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  static const _storage = FlutterSecureStorage();

  static const _tokenKey = 'aoms_access_token';
  static const _baseUrlKey = 'aoms_api_base_url';
  static const _themeModeKey = 'aoms_theme_mode';
  static const _uiScaleKey = 'aoms_ui_scale';
  static const _bookingsKeyPrefix = 'aoms_facility_bookings_u_';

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

  Future<void> saveFacilityBookingsJson(int userId, String jsonPayload) async {
    await _storage.write(
      key: '$_bookingsKeyPrefix$userId',
      value: jsonPayload,
    );
  }

  Future<String?> getFacilityBookingsJson(int userId) async {
    return _storage.read(key: '$_bookingsKeyPrefix$userId');
  }
}
