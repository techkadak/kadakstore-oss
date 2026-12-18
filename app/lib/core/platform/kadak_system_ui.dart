// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Centralized system-UI (status/navigation bars, orientation) policy.
///
/// Phase A (v2.5): previously nothing configured SystemChrome at startup
/// and the Browser toggled immersive mode ad hoc, so returning from
/// browser fullscreen could leave bars hidden or wrongly tinted. All
/// callers should go through here:
///
///  * `KadakSystemUi.applyStartupPolicy()` — once from main().
///  * `KadakSystemUi.enterBrowserFullscreen()` — browser fullscreen on.
///  * `KadakSystemUi.restoreAfterBrowserFullscreen()` — browser
///    fullscreen off / leaving the browser branch; restores the exact
///    startup policy so bars always come back.
abstract final class KadakSystemUi {
  /// Overlay style matching the app chrome: transparent bars (the app
  /// gradient shows through, edge-to-edge) with icon brightness chosen
  /// for the current theme [brightness].
  static SystemUiOverlayStyle overlayStyleFor(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      statusBarBrightness: dark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: dark
          ? Brightness.light
          : Brightness.dark,
      systemStatusBarContrastEnforced: false,
      systemNavigationBarContrastEnforced: false,
    );
  }

  /// Startup policy: edge-to-edge, all orientations allowed (the UI is
  /// responsive now — no orientation lock), transparent system bars.
  ///
  /// [brightness] defaults to the platform brightness; app.dart may
  /// re-apply with the resolved theme brightness via [applyOverlayStyle].
  static Future<void> applyStartupPolicy({Brightness? brightness}) async {
    await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(
      overlayStyleFor(
        brightness ??
            WidgetsBinding.instance.platformDispatcher.platformBrightness,
      ),
    );
  }

  /// Re-applies just the bar tint for [brightness] (theme changes).
  static void applyOverlayStyle(Brightness brightness) {
    SystemChrome.setSystemUIOverlayStyle(overlayStyleFor(brightness));
  }

  /// Browser fullscreen: hide both system bars (swipe to reveal).
  static Future<void> enterBrowserFullscreen() {
    return SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  /// Leaves browser fullscreen and restores the startup policy exactly
  /// (edge-to-edge + transparent bars), so the shell never inherits a
  /// hidden or stale-tinted status/navigation bar.
  static Future<void> restoreAfterBrowserFullscreen({Brightness? brightness}) {
    return applyStartupPolicy(brightness: brightness);
  }
}
