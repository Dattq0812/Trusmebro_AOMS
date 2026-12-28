import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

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

/// Persists resident facility booking history per user in secure storage, and
/// automatically syncs with `GET /api/dat-tien-ich` from Phase 7 backend.
class MyFacilityBookingsNotifier extends Notifier<List<FacilityBookingModel>> {
  int? _activeUserId;

  @override
  List<FacilityBookingModel> build() {
    final userId = ref.watch(authProvider.select((s) => s.user?.id));
    _activeUserId = userId;
    if (userId != null) {
      Future.microtask(() => _loadAndSync(userId));
    }
    return [];
  }

  Future<void> _loadAndSync(int userId) async {
    final storage = ref.read(tokenStorageProvider);
    final raw = await storage.getFacilityBookingsJson(userId);
    final localItems = _decodeBookings(raw);

    if (_activeUserId != userId) return;
    if (localItems.isNotEmpty) {
      state = localItems;
    }

    try {
      final remoteItems =
          await ref.read(serviceApiProvider).tryGetMyFacilityBookings();
      if (_activeUserId != userId || remoteItems == null) return;
      state = remoteItems;
      await _persist(userId, remoteItems);
    } catch (_) {
      // Keep locally persisted booking history if network fails.
    }
  }

  Future<void> refresh() async {
    final userId = _activeUserId;
    if (userId == null) return;
    await _loadAndSync(userId);
  }

  Future<void> addBooking(FacilityBookingModel booking) async {
    final updated = [
      booking,
      ...state.where((item) => item.id != booking.id),
    ];
    state = updated;
    final userId = _activeUserId;
    if (userId != null) {
      await _persist(userId, updated);
    }
  }

  Future<void> markCancelled(int bookingId) async {
    final now = DateTime.now();
    final updated = state
        .map(
          (item) => item.id == bookingId
              ? item.copyWith(trangThai: 'DA_HUY', huyLuc: now)
              : item,
        )
        .toList();
    state = updated;
    final userId = _activeUserId;
    if (userId != null) {
      await _persist(userId, updated);
    }
  }

  Future<void> _persist(int userId, List<FacilityBookingModel> items) async {
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    await ref
        .read(tokenStorageProvider)
        .saveFacilityBookingsJson(userId, encoded);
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
    NotifierProvider<MyFacilityBookingsNotifier, List<FacilityBookingModel>>(
  MyFacilityBookingsNotifier.new,
);
