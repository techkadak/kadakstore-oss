import 'dart:async';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'core/platform/kadak_system_ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Phase 8: bundled OFL fonts ka license app ke license page mein.
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/OFL-LICENSES.txt');
    yield LicenseEntryWithLineBreaks(const ['Bundled Fonts (OFL)'], text);
  });
  // Edge-to-edge, all orientations, transparent system bars. The Browser
  // restores this exact policy after fullscreen via
  // KadakSystemUi.restoreAfterBrowserFullscreen.
  unawaited(KadakSystemUi.applyStartupPolicy());
  runApp(const ProviderScope(child: KadakStoreApp()));
}
