import 'package:dio/dio.dart';

class FieldValidationError {
  final String field;
  final String message;

  const FieldValidationError({
    required this.field,
    required this.message,
  });

  factory FieldValidationError.fromJson(Map<String, dynamic> json) {
    return FieldValidationError(
      field: (json['truong'] ?? '').toString(),
      message: (json['loi'] ?? '').toString(),
    );
  }
}

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final List<FieldValidationError> details;
  final bool isNetworkError;

  const ApiException(
    this.message, {
    this.statusCode,
    this.details = const [],
    this.isNetworkError = false,
  });

  String get displayMessage {
    if (details.isEmpty) return message;
    final detailText = details
        .map((e) => e.message)
        .where((m) => m.isNotEmpty)
        .join('\n');
    if (detailText.isEmpty) return message;
    return '$message:\n$detailText';
  }

  factory ApiException.fromDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(
          'Kết nối tới máy chủ quá thời gian chờ. Vui lòng thử lại.',
          isNetworkError: true,
        );
      case DioExceptionType.connectionError:
        return const ApiException(
          'Không thể kết nối máy chủ. Vui lòng kiểm tra mạng hoặc địa chỉ backend.',
          isNetworkError: true,
        );
      case DioExceptionType.cancel:
        return const ApiException('Yêu cầu đã bị hủy.');
      case DioExceptionType.badCertificate:
        return const ApiException(
          'Chứng chỉ bảo mật máy chủ không hợp lệ.',
          isNetworkError: true,
        );
      case DioExceptionType.badResponse:
        return ApiException._fromResponse(error.response);
      case DioExceptionType.unknown:
        return const ApiException(
          'Không thể kết nối tới máy chủ. Vui lòng thử lại sau.',
          isNetworkError: true,
        );
    }
  }

  factory ApiException._fromResponse(Response<dynamic>? response) {
    final statusCode = response?.statusCode;
    final data = response?.data;

    String? serverMessage;
    final details = <FieldValidationError>[];

    if (data is Map<String, dynamic>) {
      final rawMsg = data['loi'];
      if (rawMsg is String && rawMsg.trim().isNotEmpty) {
        serverMessage = rawMsg.trim();
      }
      final rawDetails = data['chiTiet'];
      if (rawDetails is List) {
        for (final item in rawDetails) {
          if (item is Map<String, dynamic>) {
            details.add(FieldValidationError.fromJson(item));
          }
        }
      }
    }

    if (statusCode != null && statusCode >= 500) {
      return ApiException(
        'Máy chủ đang gặp sự cố. Vui lòng thử lại sau.',
        statusCode: statusCode,
      );
    }

    final fallback = switch (statusCode) {
      400 => 'Dữ liệu gửi lên không hợp lệ.',
      401 => 'Phiên đăng nhập không hợp lệ hoặc đã hết hạn.',
      403 => 'Bạn không có quyền thực hiện thao tác này.',
      404 => 'Không tìm thấy dữ liệu yêu cầu.',
      409 => 'Yêu cầu bị xung đột với trạng thái hiện tại.',
      429 => 'Bạn thao tác quá nhiều lần. Vui lòng thử lại sau ít phút.',
      _ => 'Đã xảy ra lỗi không xác định.',
    };

    return ApiException(
      serverMessage ?? fallback,
      statusCode: statusCode,
      details: details,
    );
  }

  @override
  String toString() => displayMessage;
}
