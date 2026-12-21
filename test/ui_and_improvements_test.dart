import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_apt/core/theme/app_theme.dart';
import 'package:flutter_apt/core/widgets/common_widgets.dart';
import 'package:flutter_apt/features/apartments/domain/apartment_model.dart';
import 'package:flutter_apt/features/apartments/presentation/apartment_dropdown.dart';
import 'package:flutter_apt/features/auth/presentation/auth_provider.dart';
import 'package:flutter_apt/features/auth/presentation/login_screen.dart';
import 'package:flutter_apt/features/billing/domain/billing_models.dart';
import 'package:flutter_apt/features/services/domain/service_models.dart';

class _FakeUnauthNotifier extends AuthNotifier {
  @override
  AuthState build() => const AuthState.unauthenticated();
}

void main() {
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

    test('CHO_DUYET is NOT flagged overdue while awaiting management review', () {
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
    });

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

  group('Widget tests: overflow fix, icon scaling & Dark/Light themes', () {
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
                data: const MediaQueryData(
                  textScaler: TextScaler.linear(1.3),
                ),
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
              overrides: [
                authProvider.overrideWith(_FakeUnauthNotifier.new),
              ],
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
          final effectiveBg = scaffold.backgroundColor ??
              (mode == ThemeMode.dark
                  ? AppTheme.dark.scaffoldBackgroundColor
                  : AppTheme.light.scaffoldBackgroundColor);
          expect(effectiveBg, expectedBg);
        }
      },
    );
  });
}
