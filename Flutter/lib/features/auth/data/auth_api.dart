import 'package:flutter_apt/core/network/api_client.dart';
import 'package:flutter_apt/core/network/api_exception.dart';
import 'package:flutter_apt/features/auth/domain/user_model.dart';

class AuthApi {
  final ApiClient _client;

  const AuthApi(this._client);

  Future<LoginResponse> login({
    required String email,
    required String password,
  }) async {
    final json = await _client.postJson(
      '/api/auth/dang-nhap',
      data: {
        'email': email.trim(),
        'matKhau': password,
      },
    );

    final token = json['token']?.toString() ?? '';
    final rawUser = json['nguoiDung'];
    if (token.isEmpty || rawUser is! Map<String, dynamic>) {
      throw const ApiException('Phản hồi đăng nhập không hợp lệ.');
    }

    return LoginResponse(
      token: token,
      user: UserModel.fromJson(rawUser, fallbackEmail: email.trim()),
    );
  }

  Future<UserModel> fetchMe() async {
    final json = await _client.getJson('/api/me');
    final data = json['duLieu'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Không đọc được thông tin tài khoản.');
    }
    return UserModel.fromJson(data);
  }
}
