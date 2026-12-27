import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Golden comparator with a small tolerance: CI (Linux) aur local
/// rendering mein font/anti-aliasing ka halka farak (0.5% se kam
/// pixels) test fail na kare. Bada visual change phir bhi pakda
/// jayega.
///
/// Golden bytes `goldens/<name>.png.b64` (base64 text) se aate hain,
/// PNG file se nahi. Wajah: is repo mein changes ek text-only push
/// route se jaate hain jo binary PNG nahi bhej sakta — v3.13.0 mein
/// naye golden PNG local par ban gaye lekin push nahi hue, aur CI
/// purane goldens se nayi UI compare karke 6 screen tests fail kar
/// gaya. Base64 text wahi exact PNG bytes hai, isliye comparison ki
/// strength bilkul wahi hai; sirf transport text hai.
///
/// Golden update flow:
///   flutter test test/design_tokens_visual_test.dart --update-goldens
///   dart run tool/encode_goldens.dart
/// (PNG aankh se check karke hi encode/push karo.)
class _TolerantGoldenComparator extends LocalFileComparator {
  _TolerantGoldenComparator(super.testFile);

  @override
  Future<Uint8List> getGoldenBytes(Uri golden) async {
    final goldenFile = File.fromUri(basedir.resolveUri(golden));
    final encodedFile = File('${goldenFile.path}.b64');
    if (await encodedFile.exists()) {
      final encoded = await encodedFile.readAsString();
      return Uint8List.fromList(
        base64Decode(encoded.replaceAll(RegExp(r'\s'), '')),
      );
    }
    return Uint8List.fromList(await super.getGoldenBytes(golden));
  }

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    if (result.passed || result.diffPercent <= 0.005) {
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    throw FlutterError(error);
  }
}

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final previous = goldenFileComparator;
  if (previous is LocalFileComparator) {
    goldenFileComparator = _TolerantGoldenComparator(
      Uri.parse('test/flutter_test_config.dart'),
    );
  }
  await testMain();
}
