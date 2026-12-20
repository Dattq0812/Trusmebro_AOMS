import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_apt/core/network/api_exception.dart';
import 'package:flutter_apt/core/utils/formatters.dart';
import 'package:flutter_apt/features/apartments/domain/apartment_model.dart';
import 'package:flutter_apt/features/auth/domain/user_model.dart';
import 'package:flutter_apt/features/billing/domain/billing_models.dart';
import 'package:flutter_apt/features/incidents/domain/incident_models.dart';
import 'package:flutter_apt/features/notifications/domain/notification_model.dart';
import 'package:flutter_apt/features/payment/domain/payment_model.dart';
import 'package:flutter_apt/features/services/domain/service_models.dart';
import 'package:flutter_apt/features/visitors/domain/visitor_model.dart';

void main() {
  group('Formatters & parsers', () {
    test('parseDouble handles PostgreSQL numeric strings and numbers', () {
      expect(parseDouble('65.50'), 65.5);
      expect(parseDouble('479500.00'), 479500.0);
      expect(parseDouble(7000), 7000.0);
      expect(parseDouble(null, fallback: -1), -1);
    });

    test('formatCurrency formats Vietnamese Dong cleanly', () {
      expect(formatCurrency(479500), '479.500 đ');
      expect(formatCurrency(0), '0 đ');
    });

    test('formatIsoWithOffset satisfies AOMS backend ISO-8601 tz regex', () {
      final iso = formatIsoWithOffset(DateTime(2026, 12, 20, 9, 30, 0));
      final backendRegex =
          RegExp(r'^\d{4}-\d{2}-\d{2}T.*(?:Z|[+-]\d{2}:\d{2})$');
      expect(backendRegex.hasMatch(iso), isTrue, reason: 'Actual: $iso');
    });
  });

  group('Backend JSON contract models', () {
    test('UserModel parses /api/me payload', () {
      final user = UserModel.fromJson({
        'id': 2,
        'email': 'resident@example.com',
        'hoTen': 'Cư dân mẫu',
        'sdt': '0900000002',
        'vaiTro': 'CU_DAN',
      });
      expect(user.id, 2);
      expect(user.isResident, isTrue);
      expect(user.hoTen, 'Cư dân mẫu');
    });

    test('ApartmentModel parses /api/can-ho/:id with string numeric dienTich', () {
      final apt = ApartmentModel.fromJson({
        'id': 1,
        'toaNhaId': 1,
        'tenToaNha': 'Tòa A',
        'diaChiToaNha': '123 Đường Mẫu',
        'maCanHo': 'A-101',
        'dienTich': '65.50',
        'cuDan': [
          {
            'id': 2,
            'email': 'resident@example.com',
            'hoTen': 'Cư dân mẫu',
            'sdt': '0900000002',
            'vaiTro': 'CU_DAN',
            'vaiTroCuDan': 'CHU_SO_HUU',
            'batDau': '2026-11-01T00:00:00.000Z',
            'ketThuc': null,
          },
        ],
      });
      expect(apt.dienTich, 65.5);
      expect(apt.cuDan.length, 1);
      expect(apt.cuDan.first.vaiTroCuDan, 'CHU_SO_HUU');
    });

    test('InvoiceModel & PaymentModel parse Phase 3 billing payloads', () {
      final invoice = InvoiceModel.fromJson({
        'id': 9002,
        'canHoId': 9001,
        'maCanHo': 'DEMO-101',
        'toaNhaId': 900,
        'tenToaNha': 'Tòa nhà Demo',
        'thang': '2026-10',
        'tongTien': '479500.00',
        'hanNop': '2026-10-30',
        'trangThai': 'QUA_HAN',
        'chiTiet': [
          {
            'id': 9002,
            'khoanPhiId': 9001,
            'tenKhoan': 'Phí quản lý mẫu',
            'soLuong': '68.50',
            'donGia': '7000.00',
            'thanhTien': '479500.00',
          },
        ],
      });
      expect(invoice.tongTien, 479500.0);
      expect(invoice.canSubmitPayment, isTrue);
      expect(invoice.chiTiet.length, 1);

      final payment = PaymentModel.fromJson({
        'id': 10,
        'hoaDonId': 9002,
        'nguoiDungId': 2,
        'maGiaoDich': 'TXN-001',
        'soTien': '479500.00',
        'phuongThuc': 'CHUYEN_KHOAN',
        'trangThai': 'CHO_DUYET',
        'ghiChu': null,
        'taoLuc': '2026-11-01T08:00:00.000Z',
      });
      expect(payment.soTien, 479500.0);
      expect(payment.phuongThucLabel, 'Chuyển khoản ngân hàng');
    });

    test('IncidentModel parses detail with history and rating', () {
      final incident = IncidentModel.fromJson({
        'id': 5,
        'nguoiDungId': 2,
        'nguoiTao': 'Cư dân mẫu',
        'canHoId': 1,
        'maCanHo': 'A-101',
        'toaNhaId': 1,
        'tenToaNha': 'Tòa A',
        'tieuDe': 'Hỏng đèn hành lang',
        'moTa': 'Đèn tầng 5 bị nhấp nháy',
        'danhMuc': 'Điện',
        'trangThai': 'DA_HOAN_TAT',
        'taoLuc': '2026-11-10T09:00:00.000Z',
        'lichSu': [
          {
            'id': 1,
            'nguoiDungId': 2,
            'nguoiDung': 'Cư dân mẫu',
            'hanhDong': 'TAO_MOI',
            'trangThaiCu': null,
            'trangThaiMoi': 'MOI',
            'ghiChu': null,
            'taoLuc': '2026-11-10T09:00:00.000Z',
          },
        ],
        'danhGia': null,
      });
      expect(incident.canRate, isTrue);
      expect(incident.lichSu.length, 1);
    });

    test('FacilityModel, VisitorModel, NotificationModel parse Phase 5-6 payloads', () {
      final facility = FacilityModel.fromJson({
        'id': 1,
        'toaNhaId': 1,
        'ten': 'Phòng sinh hoạt',
        'moTa': 'Đặt theo khung giờ',
        'sucChua': 20,
        'dangHoatDong': true,
        'khungGio': [
          {
            'id': 3,
            'batDau': '2026-12-20T09:00:00+07:00',
            'ketThuc': '2026-12-20T10:00:00+07:00',
            'sucChua': 10,
            'daDat': 4,
            'conTrong': 6,
          },
        ],
      });
      expect(facility.khungGio.single.conTrong, 6);
      expect(facility.khungGio.single.isAvailable, isTrue);

      final visitor = VisitorModel.fromJson({
        'id': 7,
        'nguoiDungId': 2,
        'canHoId': 1,
        'maCanHo': 'A-101',
        'tenKhach': 'Nguyễn Văn B',
        'giayTo': '079099001122',
        'batDau': '2026-12-20T09:00:00+07:00',
        'ketThuc': '2026-12-20T11:00:00+07:00',
        'ghiChu': 'Bạn đến chơi',
        'taoLuc': '2026-12-17T10:00:00.000Z',
      });
      expect(visitor.tenKhach, 'Nguyễn Văn B');

      final notif = NotificationModel.fromJson({
        'id': 9,
        'tieuDe': 'Bảo trì hệ thống nước',
        'noiDung': 'Tạm ngưng cấp nước từ 09:00 đến 11:00.',
        'phamVi': 'TOA_NHA',
        'toaNhaId': 1,
        'canHoId': null,
        'taoLuc': '2026-12-17T08:00:00.000Z',
        'daDocLuc': null,
      });
      expect(notif.isRead, isFalse);
    });

    test('ApiException parses backend error envelope with chiTiet', () {
      final dioError = DioException(
        requestOptions: RequestOptions(path: '/api/su-co'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/api/su-co'),
          statusCode: 400,
          data: {
            'thanhCong': false,
            'loi': 'Dữ liệu không hợp lệ',
            'chiTiet': [
              {'truong': 'tieuDe', 'loi': 'Tiêu đề không hợp lệ'},
            ],
          },
        ),
      );

      final ex = ApiException.fromDioException(dioError);
      expect(ex.statusCode, 400);
      expect(ex.message, 'Dữ liệu không hợp lệ');
      expect(ex.details.length, 1);
      expect(ex.displayMessage, contains('Tiêu đề không hợp lệ'));
    });
  });
}
