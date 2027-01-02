import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'package:flutter_apt/core/config/api_config.dart';
import 'package:flutter_apt/core/network/api_exception.dart';
import 'package:flutter_apt/core/storage/token_storage.dart';

typedef UnauthorizedCallback = Future<void> Function();

class ApiClient {
  final TokenStorage tokenStorage;
  UnauthorizedCallback? _onUnauthorized;
  String _baseUrl;

  late final Dio dio;

  ApiClient(this.tokenStorage, {String? initialBaseUrl})
      : _baseUrl = ApiConfig.normalizeBaseUrl(initialBaseUrl ?? ApiConfig.baseUrl) {
    dio = Dio(
      BaseOptions(
        baseUrl: _baseUrl,
        connectTimeout: ApiConfig.connectTimeout,
        receiveTimeout: ApiConfig.receiveTimeout,
        sendTimeout: ApiConfig.sendTimeout,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          options.baseUrl = _baseUrl;
          final token =
              await tokenStorage.getToken(expectedServerUrl: _baseUrl);

          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          } else {
            options.headers.remove('Authorization');
          }

          handler.next(options);
        },
        onError: (error, handler) async {
          final isLoginRequest =
              error.requestOptions.path.contains('/api/auth/dang-nhap');
          if (error.response?.statusCode == 401 && !isLoginRequest) {
            await tokenStorage.deleteToken();
            final callback = _onUnauthorized;
            if (callback != null) {
              await callback();
            }
          }
          handler.next(error);
        },
      ),
    );
  }

  String get baseUrl => _baseUrl;

  void setBaseUrl(String url) {
    _baseUrl = ApiConfig.normalizeBaseUrl(url);
    dio.options.baseUrl = _baseUrl;
  }

  void setUnauthorizedCallback(UnauthorizedCallback? callback) {
    _onUnauthorized = callback;
  }

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
      );
      return _extractMap(response);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? data,
  }) async {
    try {
      final response = await dio.post<dynamic>(path, data: data);
      return _extractMap(response);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> patchJson(
    String path, {
    Map<String, dynamic>? data,
  }) async {
    try {
      final response = await dio.patch<dynamic>(path, data: data);
      return _extractMap(response);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> deleteNoContent(String path) async {
    try {
      await dio.delete<dynamic>(path);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> putBytes(
    String path,
    Uint8List bytes, {
    required String contentType,
  }) async {
    try {
      final response = await dio.put<dynamic>(
        path,
        data: Stream<List<int>>.fromIterable([bytes]),
        options: Options(
          contentType: contentType,
          headers: {
            Headers.contentLengthHeader: bytes.length,
            'Accept': 'application/json',
          },
        ),
      );
      return _extractMap(response);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Uint8List> getBytes(
    String path, {
    String accept = 'application/pdf, application/octet-stream',
  }) async {
    try {
      final response = await dio.get<List<int>>(
        path,
        options: Options(
          responseType: ResponseType.bytes,
          headers: {'Accept': accept},
        ),
      );
      final bytes = response.data;
      if (bytes == null || bytes.isEmpty) {
        throw const ApiException('Không tải được dữ liệu tệp từ máy chủ.');
      }
      return Uint8List.fromList(bytes);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> checkHealth() async {
    return getJson('/health');
  }

  Map<String, dynamic> _extractMap(Response<dynamic> response) {
    final data = response.data;
    if (data is Map<String, dynamic>) {
      if (data['thanhCong'] == false) {
        final msg = data['loi']?.toString() ?? 'Yêu cầu thất bại.';
        throw ApiException(msg, statusCode: response.statusCode);
      }
      return data;
    }
    throw ApiException(
      'Định dạng phản hồi từ máy chủ không hợp lệ.',
      statusCode: response.statusCode,
    );
  }
}
