import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_apt/core/network/providers.dart';

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    Future.microtask(_load);
    return ThemeMode.system;
  }

  Future<void> _load() async {
    final saved = await ref.read(tokenStorageProvider).getThemeMode();
    if (saved == null) return;
    state = switch (saved) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    final serialized = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await ref.read(tokenStorageProvider).saveThemeMode(serialized);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// Optional UI text & icon scale override.
/// When `null`, follows the Android/iOS system font & display scale (clamped safely).
class UiScaleNotifier extends Notifier<double?> {
  @override
  double? build() {
    Future.microtask(_load);
    return null;
  }

  Future<void> _load() async {
    final saved = await ref.read(tokenStorageProvider).getUiScale();
    if (saved == null || saved.isEmpty) return;
    final parsed = double.tryParse(saved);
    if (parsed != null && parsed >= 0.85 && parsed <= 1.35) {
      state = parsed;
    }
  }

  Future<void> setScale(double? scale) async {
    state = scale;
    await ref.read(tokenStorageProvider).saveUiScale(scale?.toString());
  }
}

final uiScaleProvider = NotifierProvider<UiScaleNotifier, double?>(
  UiScaleNotifier.new,
);
