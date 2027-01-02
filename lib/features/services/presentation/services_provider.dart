import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_apt/core/network/api_exception.dart';
import 'package:flutter_apt/core/network/providers.dart';
import 'package:flutter_apt/features/auth/presentation/auth_provider.dart';
import 'package:flutter_apt/features/services/data/service_api.dart';
import 'package:flutter_apt/features/services/domain/service_models.dart';

final serviceApiProvider = Provider<ServiceApi>((ref) {
  return ServiceApi(ref.watch(apiClientProvider));
});

final facilitiesProvider = FutureProvider<List<FacilityModel>>((ref) async {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return [];
  return ref.watch(serviceApiProvider).getFacilities();
});

final catalogServicesProvider =
    FutureProvider<List<CatalogServiceModel>>((ref) async {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return [];
  return ref.watch(serviceApiProvider).getCatalogServices();
});

final serviceSlotsProvider =
    FutureProvider.family<List<ServiceSlotModel>, int>((ref, serviceId) async {
  ref.watch(authProvider.select((s) => s.user?.id));
  return ref.watch(serviceApiProvider).getServiceSlots(serviceId);
});

final myServiceBookingsProvider =
    FutureProvider<List<ServiceBookingModel>>((ref) async {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return [];
  return ref.watch(serviceApiProvider).getMyServiceBookings();
});

final elevatorRegistrationsProvider =
    FutureProvider<List<ElevatorRegistrationModel>>((ref) async {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return [];
  return ref.watch(serviceApiProvider).getElevatorRegistrations();
});

final serviceRegistrationsProvider =
    FutureProvider<List<ServiceRegistrationModel>>((ref) async {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return [];
  return ref.watch(serviceApiProvider).getServiceRegistrations();
});

class FacilityBookingsState {
  final List<FacilityBookingModel> bookings;
  final bool isStaleCache;
  final String? syncError;

  const FacilityBookingsState({
    this.bookings = const [],
    this.isStaleCache = false,
    this.syncError,
  });

  int activeBookedQuantityForSlot(int slotId) {
    return bookings
        .where((b) => b.khungGioId == slotId && b.trangThai == 'DA_DAT')
        .fold<int>(0, (sum, b) => sum + b.soLuong);
  }
}

/// Persists resident facility booking history scoped by BOTH backend URL and
/// user ID, syncs with `GET /api/dat-tien-ich`, and surfaces stale/sync-error
/// state cleanly instead of silently masking backend errors.
class MyFacilityBookingsNotifier extends Notifier<FacilityBookingsState> {
  int? _activeUserId;
  String? _activeServerUrl;

  @override
  FacilityBookingsState build() {
    final userId = ref.watch(authProvider.select((s) => s.user?.id));
    final serverUrl = ref.watch(serverUrlProvider);
    _activeUserId = userId;
    _activeServerUrl = serverUrl;
    if (userId != null) {
      Future.microtask(() => _loadAndSync(serverUrl, userId));
    }
    return const FacilityBookingsState();
  }

  Future<void> _loadAndSync(String serverUrl, int userId) async {
    final storage = ref.read(tokenStorageProvider);
    final raw = await storage.getFacilityBookingsJson(
      baseUrl: serverUrl,
      userId: userId,
    );
    final localItems = _decodeBookings(raw);

    if (_activeUserId != userId || _activeServerUrl != serverUrl) return;
    if (localItems.isNotEmpty) {
      state = FacilityBookingsState(
        bookings: localItems,
        isStaleCache: true,
      );
    }

    try {
      final remoteItems =
          await ref.read(serviceApiProvider).tryGetMyFacilityBookings();
      if (_activeUserId != userId || _activeServerUrl != serverUrl) return;
      if (remoteItems == null) {
        // Legacy backend without GET /api/dat-tien-ich (404).
        state = FacilityBookingsState(
          bookings: localItems,
          isStaleCache: localItems.isNotEmpty,
        );
        return;
      }
      state = FacilityBookingsState(
        bookings: remoteItems,
        isStaleCache: false,
      );
      await _persist(serverUrl, userId, remoteItems);
    } on ApiException catch (e) {
      if (_activeUserId != userId || _activeServerUrl != serverUrl) return;
      state = FacilityBookingsState(
        bookings: state.bookings,
        isStaleCache: true,
        syncError: 'Không đồng bộ được lịch đặt tiện ích: ${e.displayMessage}',
      );
    } catch (e) {
      if (_activeUserId != userId || _activeServerUrl != serverUrl) return;
      state = FacilityBookingsState(
        bookings: state.bookings,
        isStaleCache: true,
        syncError: 'Không đồng bộ được lịch đặt tiện ích từ máy chủ.',
      );
    }
  }

  Future<void> refresh() async {
    final userId = _activeUserId;
    final serverUrl = _activeServerUrl;
    if (userId == null || serverUrl == null) return;
    await _loadAndSync(serverUrl, userId);
  }

  Future<void> addBooking(FacilityBookingModel booking) async {
    final updated = [
      booking,
      ...state.bookings.where((item) => item.id != booking.id),
    ];
    state = FacilityBookingsState(
      bookings: updated,
      isStaleCache: false,
    );
    final userId = _activeUserId;
    final serverUrl = _activeServerUrl;
    if (userId != null && serverUrl != null) {
      await _persist(serverUrl, userId, updated);
    }
  }

  Future<void> markCancelled(int bookingId) async {
    final now = DateTime.now();
    final updated = state.bookings
        .map(
          (item) => item.id == bookingId
              ? item.copyWith(trangThai: 'DA_HUY', huyLuc: now)
              : item,
        )
        .toList();
    state = FacilityBookingsState(
      bookings: updated,
      isStaleCache: false,
    );
    final userId = _activeUserId;
    final serverUrl = _activeServerUrl;
    if (userId != null && serverUrl != null) {
      await _persist(serverUrl, userId, updated);
    }
  }

  Future<void> _persist(
    String serverUrl,
    int userId,
    List<FacilityBookingModel> items,
  ) async {
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    await ref.read(tokenStorageProvider).saveFacilityBookingsJson(
          baseUrl: serverUrl,
          userId: userId,
          jsonPayload: encoded,
        );
  }

  List<FacilityBookingModel> _decodeBookings(String? raw) {
    if (raw == null || raw.trim().isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(FacilityBookingModel.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }
}

final myFacilityBookingsProvider =
    NotifierProvider<MyFacilityBookingsNotifier, FacilityBookingsState>(
  MyFacilityBookingsNotifier.new,
);
