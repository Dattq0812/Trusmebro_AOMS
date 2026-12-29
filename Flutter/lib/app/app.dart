import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_apt/app/router.dart';
import 'package:flutter_apt/core/theme/app_theme.dart';
import 'package:flutter_apt/core/theme/theme_provider.dart';

class AomsApp extends ConsumerWidget {
  const AomsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);
    final uiScale = ref.watch(uiScaleProvider);

    return MaterialApp.router(
      title: 'AOMS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        final effectiveScaler = uiScale != null
            ? TextScaler.linear(uiScale)
            : media.textScaler.clamp(
                minScaleFactor: 0.85,
                maxScaleFactor: 1.35,
              );
        return MediaQuery(
          data: media.copyWith(textScaler: effectiveScaler),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
