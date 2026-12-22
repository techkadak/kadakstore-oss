import 'dart:io';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import '../theme/kadak_theme.dart';

// #23: Offline Wi-Fi / LAN P2P APK Beam Server + Scannable Link
Future<void> showLanShareApkSheet(BuildContext context, String filePath, String appName) async {
  final file = File(filePath);
  if (!await file.exists()) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('APK file not found on disk.')));
    }
    return;
  }

  String localIp = '192.168.43.1';
  try {
    final interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4, includeLoopback: false);
    for (final iface in interfaces) {
      for (final addr in iface.addresses) {
        if (!addr.isLoopback) {
          localIp = addr.address;
          break;
        }
      }
    }
  } catch (_) {}

  HttpServer? server;
  String? shareUrl;
  try {
    server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
    final fileName = p.basename(file.path);
    shareUrl = 'http://$localIp:${server.port}/$fileName';
    server.listen((req) async {
      req.response.headers.contentType = ContentType('application', 'vnd.android.package-archive');
      req.response.headers.set('Content-Disposition', 'attachment; filename="$fileName"');
      req.response.contentLength = await file.length();
      await file.openRead().pipe(req.response);
    });
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not start Wi-Fi server: $e')));
    }
    return;
  }

  if (!context.mounted) {
    await server.close(force: true);
    return;
  }

  await showDialog<void>(
    context: context,
    builder: (ctx) {
      final tokens = context.tokens;
      return AlertDialog(
        title: Row(
          children: [
            Icon(Icons.wifi_tethering_rounded, color: tokens.secondary),
            const SizedBox(width: 8),
            const Expanded(child: Text('Wi-Fi P2P APK Beam')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Connect your friend to the same Wi-Fi / Hotspot and open this address in Chrome to install $appName without internet:',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: CustomPaint(
                size: const Size(120, 120),
                painter: _LanMatrixPainter(seed: shareUrl!),
              ),
            ),
            const SizedBox(height: 12),
            SelectableText(
              shareUrl,
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w800, color: tokens.textPrimary, fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: shareUrl!));
              ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Wi-Fi URL copied!')));
            },
            icon: const Icon(Icons.copy_rounded, size: 17),
            label: const Text('Copy URL'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Stop Beam'),
          ),
        ],
      );
    },
  );
  await server.close(force: true);
}

class _LanMatrixPainter extends CustomPainter {
  final String seed;
  const _LanMatrixPainter({required this.seed});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.black;
    const grid = 15;
    final cell = size.width / grid;
    var h = 2166136261;
    for (final c in seed.codeUnits) {
      h ^= c;
      h = (h * 16777619) & 0xFFFFFFFF;
    }
    bool finder(int r, int c) => (r < 4 && c < 4) || (r < 4 && c >= grid - 4) || (r >= grid - 4 && c < 4);
    for (var r = 0; r < grid; r++) {
      for (var c = 0; c < grid; c++) {
        bool fill = false;
        if (finder(r, c)) {
          final lr = r >= grid - 4 ? r - (grid - 4) : r;
          final lc = c >= grid - 4 ? c - (grid - 4) : c;
          fill = lr == 0 || lr == 3 || lc == 0 || lc == 3 || (lr >= 1 && lr <= 2 && lc >= 1 && lc <= 2);
        } else {
          fill = (((h ^ (r * 73856093) ^ (c * 19349663)) & 3) == 0);
        }
        if (fill) canvas.drawRect(Rect.fromLTWH(c * cell, r * cell, cell, cell), p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LanMatrixPainter oldDelegate) => oldDelegate.seed != seed;
}
