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

class SessionFacilityBookingsNotifier
    extends Notifier<List<FacilityBookingModel>> {
  @override
  List<FacilityBookingModel> build() {
    ref.watch(authProvider.select((s) => s.user?.id));
    return [];
  }

  void addBooking(FacilityBookingModel booking) {
    state = [booking, ...state];
  }

  void removeBooking(int bookingId) {
    state = state.where((item) => item.id != bookingId).toList();
  }
}

final sessionFacilityBookingsProvider = NotifierProvider<
    SessionFacilityBookingsNotifier, List<FacilityBookingModel>>(
  SessionFacilityBookingsNotifier.new,
);
