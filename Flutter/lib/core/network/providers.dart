import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_apt/core/config/api_config.dart';
import 'package:flutter_apt/core/network/api_client.dart';
import 'package:flutter_apt/core/storage/token_storage.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) {
  return TokenStorage();
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final storage = ref.watch(tokenStorageProvider);
  return ApiClient(storage);
});

class ServerUrlNotifier extends Notifier<String> {
  @override
  String build() {
    Future.microtask(_loadSavedUrl);
    return ApiConfig.baseUrl;
  }

  Future<void> _loadSavedUrl() async {
    final storage = ref.read(tokenStorageProvider);
    final saved = await storage.getBaseUrl();
    if (saved != null && saved.trim().isNotEmpty) {
      final normalized = ApiConfig.normalizeBaseUrl(saved);
      ref.read(apiClientProvider).setBaseUrl(normalized);
      state = normalized;
    }
  }

  Future<void> updateUrl(String rawUrl) async {
    final normalized = ApiConfig.normalizeBaseUrl(rawUrl);
    final storage = ref.read(tokenStorageProvider);
    await storage.saveBaseUrl(normalized);
    ref.read(apiClientProvider).setBaseUrl(normalized);
    state = normalized;
  }

  Future<void> resetToDefault() async {
    final storage = ref.read(tokenStorageProvider);
    await storage.deleteBaseUrl();
    ref.read(apiClientProvider).setBaseUrl(ApiConfig.baseUrl);
    state = ApiConfig.baseUrl;
  }
}

final serverUrlProvider = NotifierProvider<ServerUrlNotifier, String>(
  ServerUrlNotifier.new,
);
