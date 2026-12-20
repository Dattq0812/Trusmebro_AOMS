import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_apt/core/network/providers.dart';
import 'package:flutter_apt/features/apartments/data/apartment_api.dart';
import 'package:flutter_apt/features/apartments/domain/apartment_model.dart';
import 'package:flutter_apt/features/auth/presentation/auth_provider.dart';

final apartmentApiProvider = Provider<ApartmentApi>((ref) {
  return ApartmentApi(ref.watch(apiClientProvider));
});

final apartmentsProvider = FutureProvider<List<ApartmentModel>>((ref) async {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return [];
  return ref.watch(apartmentApiProvider).getMyApartments();
});

final apartmentDetailProvider =
    FutureProvider.family<ApartmentModel, int>((ref, id) async {
  ref.watch(authProvider.select((s) => s.user?.id));
  return ref.watch(apartmentApiProvider).getApartmentDetail(id);
});

final buildingFeesProvider = FutureProvider<List<FeeItemModel>>((ref) async {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return [];
  return ref.watch(apartmentApiProvider).getBuildingFees();
});
