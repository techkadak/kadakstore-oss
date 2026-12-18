// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// System-UI handling for Miku Browser fullscreen video.
///
/// Kept inside the browser feature (instead of depending on the app-wide
/// system-UI manager) so entering/leaving WebView fullscreen always
/// restores a known-good state: edge-to-edge mode plus an overlay style
/// whose icon brightness matches the current theme. Without the overlay
/// restore, exiting immersive mode can leave status/navigation bar icons
/// unreadable (e.g. white icons on a light theme).
class BrowserSystemUi {
  const BrowserSystemUi._();

  /// Hide system bars for fullscreen video playback.
  static Future<void> enterFullscreen() {
    return SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  /// Leave fullscreen: back to edge-to-edge with bar icons readable on a
  /// background of the given theme [brightness].
  static Future<void> exitFullscreen({required Brightness brightness}) async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    final dark = brightness == Brightness.dark;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: dark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: dark
            ? Brightness.light
            : Brightness.dark,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
    );
  }
}
