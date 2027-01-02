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

  Future<bool> updateUrl(String rawUrl) async {
    final normalized = ApiConfig.normalizeBaseUrl(rawUrl);
    final changed = normalized != state;
    final storage = ref.read(tokenStorageProvider);
    if (changed) {
      // Never transfer an auth token belonging to the old backend URL.
      await storage.deleteToken();
    }
    await storage.saveBaseUrl(normalized);
    ref.read(apiClientProvider).setBaseUrl(normalized);
    state = normalized;
    return changed;
  }

  Future<bool> resetToDefault() async {
    final defaultUrl = ApiConfig.normalizeBaseUrl(ApiConfig.baseUrl);
    final changed = defaultUrl != state;
    final storage = ref.read(tokenStorageProvider);
    if (changed) {
      await storage.deleteToken();
    }
    await storage.deleteBaseUrl();
    ref.read(apiClientProvider).setBaseUrl(defaultUrl);
    state = defaultUrl;
    return changed;
  }
}

final serverUrlProvider = NotifierProvider<ServerUrlNotifier, String>(
  ServerUrlNotifier.new,
);
