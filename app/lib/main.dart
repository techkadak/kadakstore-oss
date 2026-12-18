import 'dart:async';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'core/platform/kadak_system_ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Edge-to-edge, all orientations, transparent system bars. The Browser
  // restores this exact policy after fullscreen via
  // KadakSystemUi.restoreAfterBrowserFullscreen.
  unawaited(KadakSystemUi.applyStartupPolicy());
  runApp(const ProviderScope(child: KadakStoreApp()));
}
