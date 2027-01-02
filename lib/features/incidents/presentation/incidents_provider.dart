import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_apt/core/network/providers.dart';
import 'package:flutter_apt/features/auth/presentation/auth_provider.dart';
import 'package:flutter_apt/features/incidents/data/incident_api.dart';
import 'package:flutter_apt/features/incidents/domain/incident_models.dart';

final incidentApiProvider = Provider<IncidentApi>((ref) {
  return IncidentApi(ref.watch(apiClientProvider));
});

class IncidentStatusFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setStatus(String? status) => state = status;
}

final incidentStatusFilterProvider =
    NotifierProvider<IncidentStatusFilterNotifier, String?>(
  IncidentStatusFilterNotifier.new,
);

final incidentsProvider = FutureProvider<List<IncidentModel>>((ref) async {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return [];
  final status = ref.watch(incidentStatusFilterProvider);
  return ref.watch(incidentApiProvider).getIncidents(trangThai: status);
});

final allIncidentsProvider = FutureProvider<List<IncidentModel>>((ref) async {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return [];
  return ref.watch(incidentApiProvider).getIncidents();
});

final incidentDetailProvider =
    FutureProvider.family<IncidentModel, int>((ref, id) async {
  ref.watch(authProvider.select((s) => s.user?.id));
  return ref.watch(incidentApiProvider).getIncidentDetail(id);
});

final incidentPhotoProvider =
    FutureProvider.family<Uint8List, int>((ref, incidentId) async {
  ref.watch(authProvider.select((s) => s.user?.id));
  return ref.watch(incidentApiProvider).getIncidentPhoto(incidentId);
});
