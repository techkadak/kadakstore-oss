/// Golden PNGs ko base64 text (`<name>.png.b64`) mein encode karo.
///
/// Kyun: repo ka push route text-only hai, binary PNG push nahi hota.
/// Comparator (test/flutter_test_config.dart) `.png.b64` decode karke
/// wahi exact bytes compare karta hai.
///
/// Flow:
///   flutter test test/design_tokens_visual_test.dart --update-goldens
///   dart run tool/encode_goldens.dart
/// Phir `.png.b64` files commit/push karo (PNG aankh se check karke).
library;

import 'dart:convert';
import 'dart:io';

Future<void> main() async {
  final dir = Directory('test/goldens');
  if (!await dir.exists()) {
    stderr.writeln('test/goldens nahi mila — app/ se chalao.');
    exitCode = 1;
    return;
  }
  final pngs = await dir
      .list()
      .where((e) => e is File && e.path.endsWith('.png'))
      .cast<File>()
      .toList();
  pngs.sort((a, b) => a.path.compareTo(b.path));
  for (final png in pngs) {
    final encoded = base64Encode(await png.readAsBytes());
    final wrapped = StringBuffer();
    for (var i = 0; i < encoded.length; i += 76) {
      final end = i + 76 > encoded.length ? encoded.length : i + 76;
      wrapped.writeln(encoded.substring(i, end));
    }
    final out = File('${png.path}.b64');
    await out.writeAsString(wrapped.toString());
    stdout.writeln('${out.path} (${await out.length()} bytes)');
  }
}
