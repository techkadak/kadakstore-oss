import 'package:dynamic_color/dynamic_color.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/config/app_config.dart';
import 'core/providers/app_providers.dart';
import 'core/router/app_router.dart';
import 'core/theme/kadak_theme.dart';
import 'core/theme/theme_models.dart';

class KadakStoreApp extends ConsumerWidget {
  const KadakStoreApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(settingsProvider);
    final themeCfg = prefs.theme;

    return DynamicColorBuilder(
      builder: (ColorScheme? dynamicLight, ColorScheme? dynamicDark) {
        final lightTheme = buildKadakTheme(
          themeCfg,
          platformBrightness: Brightness.light,
          dynamicLight: dynamicLight,
          dynamicDark: dynamicDark,
        );
        final darkTheme = buildKadakTheme(
          themeCfg,
          platformBrightness: Brightness.dark,
          dynamicLight: dynamicLight,
          dynamicDark: dynamicDark,
        );

        final themeMode = switch (themeCfg.themeMode) {
          ThemeModeChoice.light => ThemeMode.light,
          ThemeModeChoice.dark => ThemeMode.dark,
          ThemeModeChoice.system => ThemeMode.system,
        };

        return MaterialApp.router(
          title: AppConfig.appName,
          debugShowCheckedModeBanner: false,
          theme: lightTheme,
          darkTheme: darkTheme,
          themeMode: themeMode,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(themeCfg.uiFontScale),
            ),
            child: child ?? const SizedBox.shrink(),
          ),
          themeAnimationDuration: Duration(
            milliseconds: (300 * themeCfg.animationIntensity.scale).round(),
          ),
          routerConfig: appRouter,
        );
      },
    );
  }
}
