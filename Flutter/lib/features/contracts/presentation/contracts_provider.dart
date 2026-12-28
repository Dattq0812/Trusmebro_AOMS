import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_apt/core/network/providers.dart';
import 'package:flutter_apt/features/auth/presentation/auth_provider.dart';
import 'package:flutter_apt/features/contracts/data/contract_api.dart';
import 'package:flutter_apt/features/contracts/domain/contract_model.dart';

final contractApiProvider = Provider<ContractApi>((ref) {
  return ContractApi(ref.watch(apiClientProvider));
});

final contractsProvider = FutureProvider<List<ContractModel>>((ref) async {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return [];
  return ref.watch(contractApiProvider).getContracts();
});

final contractDetailProvider =
    FutureProvider.family<ContractModel, int>((ref, id) async {
  ref.watch(authProvider.select((s) => s.user?.id));
  return ref.watch(contractApiProvider).getContractDetail(id);
});
