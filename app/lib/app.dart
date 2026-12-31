import 'package:dynamic_color/dynamic_color.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/config/app_config.dart';
import 'core/effects/fx_widgets.dart';
import 'core/effects/kadak_loader.dart';
import 'core/platform/kadak_system_ui.dart';
import 'core/providers/app_providers.dart';
import 'core/responsive/kadak_performance_mode.dart';
import 'core/router/app_router.dart';
import 'core/theme/kadak_theme.dart';
import 'core/theme/premium_design.dart';
import 'core/theme/theme_models.dart';
import 'core/ui_themes/anime_video_background.dart';
import 'core/winter/winter_snow.dart';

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

        final themeMode = switch (themeCfg.appearanceMode) {
          AppearanceMode.light => ThemeMode.light,
          AppearanceMode.dark || AppearanceMode.amoled => ThemeMode.dark,
          AppearanceMode.system => ThemeMode.system,
        };

        return MaterialApp.router(
          title: AppConfig.appName,
          debugShowCheckedModeBanner: false,
          theme: lightTheme,
          darkTheme: darkTheme,
          themeMode: themeMode,
          builder: (context, child) {
            final media = MediaQuery.of(context);
            final brightness = switch (themeMode) {
              ThemeMode.light => Brightness.light,
              ThemeMode.dark => Brightness.dark,
              ThemeMode.system => media.platformBrightness,
            };
            return KadakEffectsScope(
              config: themeCfg.effects,
              child: KadakPerformanceScope(
                mode: prefs.performanceMode,
                child: AnnotatedRegion<SystemUiOverlayStyle>(
                  value: KadakSystemUi.overlayStyleFor(brightness),
                  child: MediaQuery(
                    data: media.copyWith(
                      // Compose, don't override: the user's in-app UI font
                      // scale multiplies the system text scaler (which may
                      // be non-linear on Android 14+), so accessibility
                      // font sizes keep working.
                      textScaler: _ComposedTextScaler(
                        media.textScaler,
                        themeCfg.uiFontScale,
                      ),
                    ),
                    child: ScrollConfiguration(
                      behavior: themeCfg.effects.bounceScroll
                          ? const _KadakScrollBehavior()
                          : const MaterialScrollBehavior(),
                      // Splash par text intro hi launch animation hai;
                      // LaunchFx overlay wahan suppress (double intro
                      // khatm, v3.7.0). Baaki screens par pehle jaisa.
                      child: ValueListenableBuilder<RouteInformation>(
                        valueListenable: appRouter.routeInformationProvider,
                        builder: (context, info, _) {
                          final shell = LaunchFxOverlay(
                          suppressLaunch: info.uri.path == '/splash',
                          // Winter Wonderland: poore shell par snowfall,
                          // sirf winter theme active ho tab (IgnorePointer).
                            child: WinterOverlay(
                              active: isWinterConfig(themeCfg),
                              variant: themeCfg.winterVariant,
                              child: child ?? const SizedBox.shrink(),
                            ),
                          );
                          // Anime video theme: poori video sab
                          // screens ke peeche loop chalti hai.
                          if (!themeCfg.premiumColorTheme.isAnime) {
                            return shell;
                          }
                          return AnimeVideoBackground(
                            theme: themeCfg.premiumColorTheme,
                            soundOn: themeCfg.animeThemeSound,
                            child: shell,
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
          // Theme switch par smooth crossfade (~450ms prompt ke
          // hisaab se); reduced motion par turant.
          themeAnimationDuration: Duration(
            milliseconds: themeCfg.animationIntensity.scale == 0 ? 0 : 450,
          ),
          routerConfig: appRouter,
        );
      },
    );
  }
}

/// A [TextScaler] that multiplies another scaler's output by [factor].
class _ComposedTextScaler extends TextScaler {
  final TextScaler system;
  final double factor;

  const _ComposedTextScaler(this.system, this.factor);

  @override
  double scale(double fontSize) => system.scale(fontSize) * factor;

  // ignore: deprecated_member_use
  @override
  double get textScaleFactor => scale(1);

  @override
  TextScaler clamp({
    double minScaleFactor = 0,
    double maxScaleFactor = double.infinity,
  }) {
    if (factor <= 0) {
      return this;
    }
    return _ComposedTextScaler(
      system.clamp(
        minScaleFactor: minScaleFactor / factor,
        maxScaleFactor: maxScaleFactor / factor,
      ),
      factor,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is _ComposedTextScaler &&
        other.system == system &&
        other.factor == factor;
  }

  @override
  int get hashCode => Object.hash(system, factor);
}

/// Bounce overscroll har list par (Settings se band ho sakta hai):
/// kinare par aadha follow, spring se wapas — MeeTube andaaz.
class _KadakScrollBehavior extends MaterialScrollBehavior {
  const _KadakScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const KadakBouncePhysics(parent: AlwaysScrollableScrollPhysics());
  }
}
