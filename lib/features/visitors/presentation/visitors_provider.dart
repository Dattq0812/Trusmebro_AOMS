import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_apt/core/network/providers.dart';
import 'package:flutter_apt/features/auth/presentation/auth_provider.dart';
import 'package:flutter_apt/features/visitors/data/visitor_api.dart';
import 'package:flutter_apt/features/visitors/domain/visitor_model.dart';

final visitorApiProvider = Provider<VisitorApi>((ref) {
  return VisitorApi(ref.watch(apiClientProvider));
});

final visitorsProvider = FutureProvider<List<VisitorModel>>((ref) async {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return [];
  return ref.watch(visitorApiProvider).getVisitors();
});
