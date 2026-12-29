import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:flutter_apt/core/network/api_exception.dart';
import 'package:flutter_apt/core/theme/app_theme.dart';
import 'package:flutter_apt/core/widgets/common_widgets.dart';
import 'package:flutter_apt/features/apartments/domain/apartment_model.dart';
import 'package:flutter_apt/features/apartments/presentation/apartment_dropdown.dart';
import 'package:flutter_apt/features/auth/presentation/auth_provider.dart';
import 'package:flutter_apt/features/auth/presentation/login_screen.dart';
import 'package:flutter_apt/features/billing/data/billing_api.dart';
import 'package:flutter_apt/features/billing/domain/billing_models.dart';
import 'package:flutter_apt/features/billing/presentation/billing_provider.dart';
import 'package:flutter_apt/features/billing/presentation/billing_screen.dart';
import 'package:flutter_apt/features/contracts/domain/contract_model.dart';
import 'package:flutter_apt/features/contracts/presentation/contracts_screen.dart';
import 'package:flutter_apt/features/payment/domain/payment_model.dart';
import 'package:flutter_apt/features/payment/domain/simulated_transfer_qr.dart';
import 'package:flutter_apt/features/payment/data/payment_api.dart';
import 'package:flutter_apt/features/payment/presentation/payment_create_screen.dart';
import 'package:flutter_apt/features/payment/presentation/simulated_transfer_dialog.dart';
import 'package:flutter_apt/features/payment/presentation/simulated_transfer_scanner.dart';
import 'package:flutter_apt/features/services/domain/service_models.dart';

class _FakeUnauthNotifier extends AuthNotifier {
  @override
  AuthState build() => const AuthState.unauthenticated();
}

class _FakePaymentApi implements PaymentApi {
  int confirmations = 0;
  List<PaymentModel> payments = [];
  PaymentModel? createdPayment;

  @override
  Future<PaymentModel> confirmSimulatedPayment(int id) async {
    confirmations++;
    return const PaymentModel(
      id: 8,
      hoaDonId: 10,
      nguoiDungId: 2,
      maGiaoDich: 'AOMS-test',
      soTien: 75,
      phuongThuc: 'CHUYEN_KHOAN',
      trangThai: 'DA_DUYET',
      thanhToanGiaLap: true,
      bienLai: ReceiptModel(
        id: 9,
        thanhToanId: 8,
        hoaDonId: 10,
        soBienLai: 'BL-DEMO-8',
        soTien: 75,
        thanhToanGiaLap: true,
      ),
    );
  }

  @override
  Future<PaymentModel> createPayment({
    required int hoaDonId,
    String? maGiaoDich,
    required double soTien,
    required String phuongThuc,
    String? ghiChu,
  }) async => createdPayment ?? (throw UnimplementedError());

  @override
  Future<List<PaymentModel>> getPayments() async => payments;
}

class _FakeBillingApi implements BillingApi {
  @override
  Future<ReceiptModel> getReceipt(int invoiceId) async => const ReceiptModel(
    id: 9,
    thanhToanId: 8,
    hoaDonId: 10,
    soBienLai: 'BL-DEMO-8',
    soTien: 75,
    thanhToanGiaLap: true,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeScannerPlatform extends MobileScannerPlatform {
  final captures = StreamController<BarcodeCapture>.broadcast();

  @override
  Stream<BarcodeCapture?> get barcodesStream => captures.stream;

  @override
  Stream<TorchState> get torchStateStream =>
      Stream.value(TorchState.unavailable);

  @override
  Stream<double> get zoomScaleStateStream => Stream.value(1);

  @override
  Future<MobileScannerViewAttributes> start(StartOptions options) async =>
      const MobileScannerViewAttributes(
        cameraDirection: CameraFacing.back,
        currentTorchMode: TorchState.unavailable,
        size: Size(200, 200),
        numberOfCameras: 1,
      );

  @override
  Widget buildCameraView() => const SizedBox.expand();

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}

void main() {
  group('Simulated transfer', () {
    const payment = PaymentModel(
      id: 8,
      hoaDonId: 10,
      nguoiDungId: 2,
      maGiaoDich: 'AOMS-0123456789abcdef0123',
      soTien: 75,
      phuongThuc: 'CHUYEN_KHOAN',
      trangThai: 'CHO_XAC_NHAN',
      thanhToanGiaLap: true,
      thongTinChuyenKhoan: SimulatedTransferInfo(
        nganHang: 'Ngân hàng mẫu',
        soTaiKhoan: '0000000000',
        chuTaiKhoan: 'AOMS DEMO',
        noiDung: 'AOMS-0123456789abcdef0123',
      ),
    );

    test('encodes sample bank, exact amount, reference and CRC', () {
      expect(
        buildDemoTransferQr(payment),
        '00020101021238540010A0000007270124000600000001100000000000'
        '0208QRIBFTTA53037045402755802VN62290825AOMS-0123456789abcdef01236304AE5E',
      );
    });

    test('only confirms a matching active simulated transfer', () async {
      final api = _FakePaymentApi()..payments = [payment];
      await expectLater(
        confirmScannedSimulatedPayment(api, '${buildDemoTransferQr(payment)}X'),
        throwsA(isA<ApiException>()),
      );
      api.payments = [
        const PaymentModel(
          id: 8,
          hoaDonId: 10,
          nguoiDungId: 2,
          maGiaoDich: 'AOMS-0123456789abcdef0123',
          soTien: 75,
          phuongThuc: 'CHUYEN_KHOAN',
          trangThai: 'CHO_XAC_NHAN',
          thongTinChuyenKhoan: SimulatedTransferInfo(
            nganHang: 'Ngân hàng mẫu',
            soTaiKhoan: '0000000000',
            chuTaiKhoan: 'AOMS DEMO',
            noiDung: 'AOMS-0123456789abcdef0123',
          ),
        ),
      ];
      await expectLater(
        confirmScannedSimulatedPayment(api, buildDemoTransferQr(payment)),
        throwsA(isA<ApiException>()),
      );
      expect(api.confirmations, 0);
    });

    testWidgets('requires explicit simulated confirmation', (tester) async {
      final api = _FakePaymentApi();
      String? clipboardText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            clipboardText = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [paymentApiProvider.overrideWithValue(api)],
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () =>
                      showSimulatedTransferDialog(context, payment),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byType(QrImageView), findsOneWidget);
      expect(api.confirmations, 0);
      await tester.ensureVisible(find.byTooltip('Sao chép Tài khoản mẫu'));
      await tester.tap(find.byTooltip('Sao chép Tài khoản mẫu'));
      await tester.pump();
      expect(clipboardText, '0000000000');
      await tester.ensureVisible(find.byTooltip('Sao chép Ngân hàng mẫu'));
      await tester.tap(find.byTooltip('Sao chép Ngân hàng mẫu'));
      await tester.pump();
      expect(clipboardText, 'Ngân hàng mẫu');
      await tester.tap(find.text('Xác nhận GIẢ LẬP'));
      await tester.pumpAndSettle();
      expect(api.confirmations, 1);
      expect(find.text('BL-DEMO-8'), findsOneWidget);
      expect(
        find.textContaining('không có tiền thật được xác minh'),
        findsOneWidget,
      );
    });

    testWidgets('rejects an unrelated scan and confirms a matching QR once', (
      tester,
    ) async {
      final oldPlatform = MobileScannerPlatform.instance;
      final scanner = _FakeScannerPlatform();
      MobileScannerController.resetPlatformSessionOwner();
      MobileScannerPlatform.instance = scanner;
      final api = _FakePaymentApi()..payments = [payment];
      addTearDown(() async {
        MobileScannerPlatform.instance = oldPlatform;
        MobileScannerController.resetPlatformSessionOwner();
        await scanner.captures.close();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [paymentApiProvider.overrideWithValue(api)],
          child: const MaterialApp(home: SimulatedTransferScanner()),
        ),
      );
      await tester.pumpAndSettle();
      scanner.captures.add(
        const BarcodeCapture(barcodes: [Barcode(rawValue: 'unrelated QR')]),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('QR không hợp lệ'), findsOneWidget);
      expect(api.confirmations, 0);

      await tester.tap(find.text('Quét lại'));
      await tester.pumpAndSettle();
      final capture = BarcodeCapture(
        barcodes: [Barcode(rawValue: buildDemoTransferQr(payment))],
      );
      scanner.captures.add(capture);
      scanner.captures.add(capture);
      await tester.pumpAndSettle();
      expect(api.confirmations, 1);
      expect(find.text('BL-DEMO-8'), findsOneWidget);
      expect(
        find.textContaining('không xác minh hay chuyển tiền thật'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('displaying device refreshes after a scan on another device', (
      tester,
    ) async {
      final api = _FakePaymentApi()..payments = [payment];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            paymentApiProvider.overrideWithValue(api),
            billingApiProvider.overrideWithValue(_FakeBillingApi()),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () =>
                      showSimulatedTransferDialog(context, payment),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      api.payments = [
        const PaymentModel(
          id: 8,
          hoaDonId: 10,
          nguoiDungId: 2,
          maGiaoDich: 'AOMS-0123456789abcdef0123',
          soTien: 75,
          phuongThuc: 'CHUYEN_KHOAN',
          trangThai: 'DA_DUYET',
          thanhToanGiaLap: true,
        ),
      ];
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('BL-DEMO-8'), findsOneWidget);
      expect(api.confirmations, 0);
      await tester.tap(find.text('Đóng'));
      await tester.pumpAndSettle();
    });
  });

  group('Unified invoice overdue & due-soon rules', () {
    final refDate = DateTime(2026, 12, 20);

    test('CHUA_THANH_TOAN past hanNop becomes QUA_HAN with overdue days', () {
      final inv = InvoiceModel.fromJson({
        'id': 1,
        'canHoId': 1,
        'maCanHo': 'A-101',
        'toaNhaId': 1,
        'tenToaNha': 'Tòa A',
        'thang': '2026-11',
        'tongTien': '500000',
        'hanNop': '2026-12-15',
        'trangThai': 'CHUA_THANH_TOAN',
      });

      expect(inv.effectiveStatusAt(refDate), 'QUA_HAN');
      expect(inv.overdueDaysAt(refDate), 5);
      expect(inv.isDueSoonAt(refDate), isFalse);
    });

    test(
      'CHO_DUYET is NOT flagged overdue while awaiting management review',
      () {
        final inv = InvoiceModel.fromJson({
          'id': 2,
          'canHoId': 1,
          'maCanHo': 'A-101',
          'toaNhaId': 1,
          'tenToaNha': 'Tòa A',
          'thang': '2026-11',
          'tongTien': '500000',
          'hanNop': '2026-12-10',
          'trangThai': 'CHO_DUYET',
        });

        expect(inv.effectiveStatusAt(refDate), 'CHO_DUYET');
        expect(inv.overdueDaysAt(refDate), 0);
      },
    );

    test('CHUA_THANH_TOAN within 5 days of hanNop is due soon', () {
      final inv = InvoiceModel.fromJson({
        'id': 3,
        'canHoId': 1,
        'maCanHo': 'A-101',
        'toaNhaId': 1,
        'tenToaNha': 'Tòa A',
        'thang': '2026-12',
        'tongTien': '500000',
        'hanNop': '2026-12-23',
        'trangThai': 'CHUA_THANH_TOAN',
      });

      expect(inv.effectiveStatusAt(refDate), 'CHUA_THANH_TOAN');
      expect(inv.daysUntilDueAt(refDate), 3);
      expect(inv.isDueSoonAt(refDate), isTrue);
    });
  });

  group('Persistent FacilityBookingModel serialization & cancel rules', () {
    test('round-trips toJson/fromJson and enforces cancel window', () {
      final start = DateTime(2026, 12, 25, 9, 0);
      final end = DateTime(2026, 12, 25, 10, 0);
      final original = FacilityBookingModel(
        id: 42,
        khungGioId: 7,
        nguoiDungId: 2,
        soLuong: 2,
        trangThai: 'DA_DAT',
        taoLuc: DateTime(2026, 12, 20, 8, 0),
        batDau: start,
        ketThuc: end,
        facilityName: 'Phòng sinh hoạt',
        slotSummary: '25/12/2026 • 09:00 - 10:00',
      );

      final restored = FacilityBookingModel.fromJson(original.toJson());
      expect(restored.id, 42);
      expect(restored.facilityName, 'Phòng sinh hoạt');
      expect(restored.slotSummary, '25/12/2026 • 09:00 - 10:00');
      expect(restored.canCancelAt(DateTime(2026, 12, 25, 8, 59)), isTrue);
      expect(restored.canCancelAt(DateTime(2026, 12, 25, 9, 5)), isFalse);

      final cancelled = restored.copyWith(trangThai: 'DA_HUY');
      expect(cancelled.canCancelAt(DateTime(2026, 12, 24, 10, 0)), isFalse);
      expect(cancelled.isCancelled, isTrue);
    });
  });

  group('Phase 7+ Backend Contract Alignment Models', () {
    test(
      'ApartmentModel parses Phase 7 keys and falls back to legacy keys',
      () {
        final apt = ApartmentModel.fromJson({
          'id': 5,
          'toaNhaId': 1,
          'tenToaNha': 'Tòa A',
          'maCanHo': 'A-1203',
          'dienTich': '78.5',
          'tang': 12,
          'soPhongNgu': 2,
          'soPhongTam': 2,
          'huong': 'Đông Nam',
          'trangThaiCanHo': 'DANG_SU_DUNG',
          'maDongHoDien': 'EVN-1203',
          'maDongHoNuoc': 'SAWACO-1203',
          'ghiChuBanGiao': 'Đã bàn giao đủ 2 thẻ từ',
        });

        expect(apt.tang, 12);
        expect(apt.soPhongNgu, 2);
        expect(apt.soPhongTam, 2);
        expect(apt.huong, 'Đông Nam');
        expect(apt.trangThaiCanHo, 'DANG_SU_DUNG');
        expect(apt.trangThaiCanHoLabel, 'Đang sử dụng');
        expect(apt.maDongHoDien, 'EVN-1203');
        expect(apt.maDongHoNuoc, 'SAWACO-1203');
        expect(apt.hasExtendedInfo, isTrue);

        final legacy = ApartmentModel.fromJson({
          'id': 6,
          'toaNhaId': 1,
          'tenToaNha': 'Tòa A',
          'maCanHo': 'A-101',
          'dienTich': 60,
          'trangThai': 'BAO_TRI',
          'maCongToDien': 'OLD-E',
          'maCongToNuoc': 'OLD-W',
        });
        expect(legacy.trangThaiCanHo, 'BAO_TRI');
        expect(legacy.trangThaiCanHoLabel, 'Đang bảo trì');
        expect(legacy.maDongHoDien, 'OLD-E');
        expect(legacy.maDongHoNuoc, 'OLD-W');
      },
    );

    test(
      'InvoiceModel parses Phase 7+ penalty, warning tier, and contract link',
      () {
        final inv = InvoiceModel.fromJson({
          'id': 10,
          'canHoId': 5,
          'maCanHo': 'A-1203',
          'toaNhaId': 1,
          'tenToaNha': 'Tòa A',
          'thang': '2026-11',
          'tongTien': '525000',
          'hanNop': '2026-12-01',
          'trangThai': 'QUA_HAN',
          'hopDongId': 88,
          'nguonPhatHanh': 'TU_DONG',
          'tienGoc': '500000',
          'tienPhat': '25000',
          'soNgayQuaHan': 19,
          'capCanhBao': 2,
          'maCanhBao': 'CANH_BAO_2',
          'chiTiet': [
            {
              'id': 1,
              'khoanPhiId': 1,
              'tenKhoan': 'Phí quản lý',
              'soLuong': 1,
              'donGia': 500000,
              'thanhTien': 500000,
            },
            {
              'id': 2,
              'khoanPhiId': null,
              'tenKhoan': 'Phụ thu quá hạn (5%)',
              'soLuong': 1,
              'donGia': 25000,
              'thanhTien': 25000,
              'loaiDong': 'PHU_THU_QUA_HAN',
            },
          ],
        });

        expect(inv.hopDongId, 88);
        expect(inv.isAutoIssued, isTrue);
        expect(inv.hasPenalty, isTrue);
        expect(inv.tienGoc, 500000);
        expect(inv.tienPhat, 25000);
        expect(inv.capCanhBao, 2);
        expect(inv.maCanhBao, 'CANH_BAO_2');
        expect(inv.overdueDaysAt(DateTime(2026, 12, 20)), 19);
        expect(inv.chiTiet.last.isPenalty, isTrue);
      },
    );

    test('PaymentModel parses auto-approved CHUYEN_KHOAN receipt and transfer info', () {
      final payment = PaymentModel.fromJson({
        'id': 99,
        'hoaDonId': 10,
        'nguoiDungId': 2,
        'maGiaoDich': 'AOMS-HD10-123',
        'soTien': '525000',
        'phuongThuc': 'CHUYEN_KHOAN',
        'trangThai': 'DA_DUYET',
        'thanhToanGiaLap': true,
        'bienLai': {
          'id': 50,
          'thanhToanId': 99,
          'hoaDonId': 10,
          'soBienLai': 'BL-202612-000050',
          'soTien': '525000',
          'phatHanhLuc': '2026-12-20T09:00:00.000Z',
        },
        'thongTinChuyenKhoan': {
          'nganHang': 'Vietcombank',
          'soTaiKhoan': '0123456789',
          'chuTaiKhoan': 'BAN QUAN LY CHUNG CU AOMS',
          'noiDung': 'TT HD10 A-1203',
          'laDuLieuMau': true,
        },
      });

      expect(payment.isApproved, isTrue);
      expect(payment.thanhToanGiaLap, isTrue);
      expect(payment.bienLai?.soBienLai, 'BL-202612-000050');
      expect(payment.thongTinChuyenKhoan?.nganHang, 'Vietcombank');
      expect(payment.thongTinChuyenKhoan?.laDuLieuMau, isTrue);
    });

    test(
      'ContractModel supports 2-party PDF confirmation and Main fallback',
      () {
        final draftWithPdf = ContractModel.fromJson({
          'id': 12,
          'maHopDong': 'HD-2026-012',
          'canHoId': 5,
          'maCanHo': 'A-1203',
          'toaNhaId': 1,
          'tenToaNha': 'Tòa A',
          'nguoiChoThueId': 10,
          'tenChuSoHuu': 'Nguyễn Văn Chủ',
          'nguoiThueId': 20,
          'tenNguoiThue': 'Trần Thị Thuê',
          'ngayBatDau': '2026-01-01',
          'ngayKetThuc': '2026-12-30',
          'tienThue': '12000000',
          'tienDatCoc': '24000000',
          'trangThai': 'NHAP',
          'pdfSha256': 'abc123',
          'pdfDungLuong': 204800,
          'chuSoHuuXacNhanBoi': 10,
          'chuSoHuuXacNhanLuc': '2026-12-19T10:00:00.000Z',
          'nguoiThueXacNhanBoi': null,
          'nguoiThueXacNhanLuc': null,
          'pdfDaXacNhan': false,
        });

        expect(draftWithPdf.hasPdf, isTrue);
        expect(draftWithPdf.formattedPdfSize, '200.0 KB');
        expect(draftWithPdf.canUserConfirm(10), isFalse);
        expect(draftWithPdf.hasUserConfirmed(10), isTrue);
        expect(draftWithPdf.canUserConfirm(20), isTrue);
        expect(draftWithPdf.hasUserConfirmed(20), isFalse);

        final mainSigned = ContractModel.fromJson({
          'id': 13,
          'canHoId': 5,
          'maCanHo': 'A-1203',
          'toaNhaId': 1,
          'tenToaNha': 'Tòa A',
          'nguoiThueId': 20,
          'tenNguoiThue': 'Trần Thị Thuê',
          'ngayBatDau': '2026-01-01',
          'ngayKetThuc': '2026-12-30',
          'tienThue': 10000000,
          'trangThai': 'DA_KY',
        });
        expect(mainSigned.maHopDong, 'HD-000013');
        expect(mainSigned.hasPdf, isFalse);
        expect(mainSigned.canUserConfirm(20), isFalse);
        expect(mainSigned.daysUntilExpiryAt(DateTime(2026, 12, 20)), 10);
        expect(mainSigned.isExpiringSoonAt(DateTime(2026, 12, 20)), isTrue);
      },
    );

    test(
      'FacilitySlotModel quota & Service Catalog models parse accurately',
      () {
        final slot = FacilitySlotModel.fromJson({
          'id': 1,
          'sucChua': 20,
          'gioiHanMoiNguoi': 3,
          'daDat': 10,
          'conTrong': 10,
        });
        expect(slot.maxBookableQuantity, 3);

        final nearFull = FacilitySlotModel.fromJson({
          'id': 2,
          'sucChua': 20,
          'gioiHanMoiNguoi': 4,
          'daDat': 18,
          'conTrong': 2,
        });
        expect(nearFull.maxBookableQuantity, 2);

        final svc = CatalogServiceModel.fromJson({
          'id': 7,
          'toaNhaId': 1,
          'maDichVu': 'DV-VS01',
          'ten': 'Vệ sinh điều hòa',
          'nhom': 'KỸ THUẬT',
          'donGia': '250000',
          'thoiLuongPhut': 90,
          'dangHoatDong': true,
        });
        expect(svc.isFree, isFalse);
        expect(svc.donGia, 250000);
        expect(svc.thoiLuongPhut, 90);

        final booking = ServiceBookingModel.fromJson({
          'id': 33,
          'nguoiDungId': 2,
          'canHoId': 5,
          'maCanHo': 'A-1203',
          'khungGioId': 11,
          'dichVuId': 7,
          'tenDichVu': 'Vệ sinh điều hòa',
          'batDau': '2026-12-25T09:00:00.000Z',
          'ketThuc': '2026-12-25T10:30:00.000Z',
          'soLuong': 2,
          'donGia': '250000',
          'trangThai': 'DA_DAT',
        });
        expect(booking.thanhTien, 500000);
        expect(booking.canCancelAt(DateTime.utc(2026, 12, 25, 8, 0)), isTrue);
        expect(booking.canCancelAt(DateTime.utc(2026, 12, 25, 9, 30)), isFalse);
      },
    );
  });

  group('Widget tests: overflow fix, icon scaling & Dark/Light themes', () {
    testWidgets(
      'pending transfers are filterable and not labeled awaiting approval',
      (tester) async {
        const transferInvoice = InvoiceModel(
          id: 10,
          canHoId: 5,
          maCanHo: 'TRANSFER',
          toaNhaId: 1,
          tenToaNha: 'Tòa A',
          thang: '2026-11',
          tongTien: 100,
          trangThai: 'CHO_XAC_NHAN',
        );
        const cashInvoice = InvoiceModel(
          id: 11,
          canHoId: 6,
          maCanHo: 'CASH',
          toaNhaId: 1,
          tenToaNha: 'Tòa A',
          thang: '2026-11',
          tongTien: 200,
          trangThai: 'CHO_DUYET',
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              invoicesProvider.overrideWith(
                (ref) async => [transferInvoice, cashInvoice],
              ),
              debtsProvider.overrideWith(
                (ref) async => [transferInvoice, cashInvoice],
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const BillingScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.widgetWithText(ChoiceChip, 'Chờ xác nhận'),
          200,
          scrollable: find.descendant(
            of: find.byType(ListView).first,
            matching: find.byType(Scrollable),
          ),
        );
        await tester.ensureVisible(
          find.widgetWithText(ChoiceChip, 'Chờ xác nhận'),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ChoiceChip, 'Chờ xác nhận'));
        await tester.pumpAndSettle();
        expect(find.textContaining('TRANSFER'), findsOneWidget);
        expect(find.textContaining('CASH'), findsNothing);
        await tester.tap(find.text('Công nợ'));
        await tester.pumpAndSettle();
        expect(find.text('2 chờ xử lý'), findsOneWidget);
        expect(find.text('2 chờ duyệt'), findsNothing);
      },
    );

    testWidgets(
      'ApartmentDropdownField handles very long building name at 1.35x scale without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        const apartments = [
          ApartmentModel(
            id: 1,
            toaNhaId: 2,
            tenToaNha: 'Tòa D2 - Chung cư Tân Kỳ Phú Hưng Quận Tân Phú TP.HCM',
            maCanHo: 'D2-08',
            dienTich: 72.5,
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(360, 640),
                textScaler: TextScaler.linear(1.35),
              ),
              child: Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(20),
                  child: ApartmentDropdownField(
                    apartments: apartments,
                    selectedId: 1,
                    onChanged: (_) {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byIcon(Icons.home_work_outlined), findsOneWidget);
      },
    );

    testWidgets(
      'AppTheme enables icon applyTextScaling for both Light and Dark themes',
      (tester) async {
        for (final theme in [AppTheme.light, AppTheme.dark]) {
          late IconThemeData resolvedIconTheme;
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: MediaQuery(
                data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
                child: Builder(
                  builder: (context) {
                    resolvedIconTheme = IconTheme.of(context);
                    return const Scaffold(
                      body: Center(
                        child: Icon(Icons.apartment_rounded, size: 24),
                      ),
                    );
                  },
                ),
              ),
            ),
          );

          expect(resolvedIconTheme.applyTextScaling, isTrue);
          final richText = tester.widget<RichText>(find.byType(RichText));
          expect(richText.text.style?.fontSize, closeTo(24 * 1.3, 0.01));
        }
      },
    );

    testWidgets(
      'LoginScreen & StatusBadge render cleanly in Light and Dark mode on narrow screen',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        for (final mode in [ThemeMode.light, ThemeMode.dark]) {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [authProvider.overrideWith(_FakeUnauthNotifier.new)],
              child: MaterialApp(
                theme: AppTheme.light,
                darkTheme: AppTheme.dark,
                themeMode: mode,
                home: const MediaQuery(
                  data: MediaQueryData(
                    size: Size(360, 640),
                    textScaler: TextScaler.linear(1.3),
                  ),
                  child: Column(
                    children: [
                      Expanded(child: LoginScreen()),
                      StatusBadge(code: 'QUA_HAN'),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
          final expectedBg = mode == ThemeMode.dark
              ? AppColors.dark.background
              : AppColors.light.background;
          final effectiveBg =
              scaffold.backgroundColor ??
              (mode == ThemeMode.dark
                  ? AppTheme.dark.scaffoldBackgroundColor
                  : AppTheme.light.scaffoldBackgroundColor);
          expect(effectiveBg, expectedBg);
        }
      },
    );

    testWidgets(
      'transfer without a simulated QR reports the existing backend mismatch',
      (tester) async {
        final invoice = InvoiceModel.fromJson({
          'id': 10,
          'canHoId': 5,
          'maCanHo': 'A-1203',
          'toaNhaId': 1,
          'tenToaNha': 'Tòa A',
          'thang': '2026-11',
          'tongTien': '75',
          'trangThai': 'CHUA_THANH_TOAN',
        });
        final api = _FakePaymentApi()
          ..createdPayment = const PaymentModel(
            id: 8,
            hoaDonId: 10,
            nguoiDungId: 2,
            maGiaoDich: 'AOMS-test',
            soTien: 75,
            phuongThuc: 'CHUYEN_KHOAN',
            trangThai: 'CHO_XAC_NHAN',
          );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              paymentApiProvider.overrideWithValue(api),
              invoiceDetailProvider(10).overrideWith((ref) async => invoice),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const PaymentCreateScreen(invoiceId: 10),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final submit = find.text('TẠO GIAO DỊCH CHUYỂN KHOẢN');
        await tester.ensureVisible(submit);
        await tester.tap(submit);
        await tester.pumpAndSettle();
        expect(
          find.textContaining('backend chưa trả QR giả lập hợp lệ'),
          findsOneWidget,
        );
        expect(find.textContaining('chờ Ban quản lý duyệt'), findsNothing);
      },
    );

    testWidgets(
      'PaymentCreateScreen exposes only CHUYEN_KHOAN and TIEN_MAT and renders penalty breakdown at 1.35x scale',
      (tester) async {
        tester.view.physicalSize = const Size(360, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final overdueInvoice = InvoiceModel.fromJson({
          'id': 10,
          'canHoId': 5,
          'maCanHo': 'A-1203',
          'toaNhaId': 1,
          'tenToaNha': 'Tòa A',
          'thang': '2026-11',
          'tongTien': '525000',
          'hanNop': '2026-12-01',
          'trangThai': 'QUA_HAN',
          'tienGoc': '500000',
          'tienPhat': '25000',
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              invoiceDetailProvider(10)
                  .overrideWith((ref) async => overdueInvoice),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const MediaQuery(
                data: MediaQueryData(
                  size: Size(360, 720),
                  textScaler: TextScaler.linear(1.35),
                ),
                child: PaymentCreateScreen(invoiceId: 10),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Chuyển khoản ngân hàng'), findsOneWidget);
        expect(find.text('Tiền mặt tại quầy'), findsOneWidget);
        expect(find.text('Ví điện tử'), findsNothing);
        expect(find.text('Phụ thu quá hạn'), findsOneWidget);
      },
    );

    testWidgets(
      'ContractSummaryCard renders cleanly in Light and Dark mode at 1.3x scale',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final contract = ContractModel.fromJson({
          'id': 12,
          'maHopDong': 'HD-2026-012',
          'canHoId': 5,
          'maCanHo': 'A-1203',
          'toaNhaId': 1,
          'tenToaNha': 'Tòa A - Khu phức hợp Tân Kỳ',
          'nguoiChoThueId': 10,
          'nguoiThueId': 20,
          'tenNguoiThue': 'Trần Thị Thuê',
          'ngayBatDau': '2026-01-01',
          'ngayKetThuc': '2027-01-01',
          'tienThue': '12000000',
          'trangThai': 'NHAP',
          'pdfSha256': 'sha256-sample',
          'pdfDungLuong': 153600,
        });

        for (final mode in [ThemeMode.light, ThemeMode.dark]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: mode,
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(360, 640),
                  textScaler: TextScaler.linear(1.3),
                ),
                child: Scaffold(
                  body: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      ContractSummaryCard(
                        contract: contract,
                        currentUserId: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('Cần bạn xác nhận PDF'), findsOneWidget);
          expect(find.text('Bản nháp'), findsOneWidget);
        }
      },
    );
  });
}
