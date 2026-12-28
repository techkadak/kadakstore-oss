import 'dart:io';
import 'dart:ui' as ui;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/models.dart';
import '../theme/kadak_theme.dart';
import 'app_icon_avatar.dart';
import '../logic/app_icon_logic.dart';

// #5: Shareable Branded App Poster Card + Deterministic Matrix Code
Future<void> showSharePosterSheet(BuildContext context, StoreApp app) async {
  final key = GlobalKey();
  await showDialog<void>(
    context: context,
    builder: (ctx) {
      final tokens = context.tokens;
      return Dialog(
        backgroundColor: Colors.transparent,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RepaintBoundary(
                key: key,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        const Color(0xFF0B0F17),
                        tokens.bgBottom.computeLuminance() < 0.3
                            ? tokens.bgBottom
                            : const Color(0xFF172233),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: const Color(0xFFB6FF00),
                      width: 2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFB6FF00),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'KADAKSTORE OSS',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                color: Colors.black,
                              ),
                            ),
                          ),
                          const Spacer(),
                          // Phase 9 QA: stars asal ho tabhi; ★0 nakli hai.
                          if (app.stars > 0)
                            Text(
                              '★ ${formatCompactCount(app.stars)}',
                              style: const TextStyle(
                                color: Color(0xFFFACC15),
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          AppIconAvatar(
                            imageUrl: app.iconUrl,
                            fallbackUrls: appIconFallbackUrls(app),
                            name: app.name,
                            size: 62,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  app.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  'by ${app.developerName}${app.license != null && app.license!.isNotEmpty ? ' • ${app.license}' : ''}',
                                  style: const TextStyle(
                                    color: Color(0xFF9CA3AF),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        app.tagline.isNotEmpty ? app.tagline : app.fullName,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFE5E7EB),
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              // Phase 9 QA: pehle yahan QR-jaisi nakli
                              // matrix thi jo scan nahi hoti thi — ab
                              // seedha link icon hai, jhootha QR nahi.
                              child: const SizedBox(
                                width: 56,
                                height: 56,
                                child: Icon(
                                  Icons.link_rounded,
                                  color: Colors.black,
                                  size: 34,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    app.latestVersion != null
                                        ? 'Latest: v${app.latestVersion}'
                                        : 'Open-Source Release',
                                    style: const TextStyle(
                                      color: Color(0xFFB6FF00),
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    app.repoUrl,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 10.5,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Curated on KadakStore OSS • Rohit Saini',
                                    style: TextStyle(
                                      color: Colors.white54,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FilledButton.tonal(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Close'),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: () async {
                      final boundary =
                          key.currentContext?.findRenderObject()
                              as RenderRepaintBoundary?;
                      if (boundary != null) {
                        final image = await boundary.toImage(pixelRatio: 2.5);
                        final bytes = await image.toByteData(
                          format: ui.ImageByteFormat.png,
                        );
                        if (bytes != null) {
                          final tmp = await getTemporaryDirectory();
                          final file = File(
                            p.join(tmp.path, '${app.id}_poster.png'),
                          );
                          await file.writeAsBytes(bytes.buffer.asUint8List());
                          await Share.shareXFiles(
                            [XFile(file.path)],
                            text:
                                '${app.name} — KadakStore par dekho\n${app.repoUrl}',
                          );
                          return;
                        }
                      }
                      await Share.share(
                        '${app.name} — KadakStore par dekho\n${app.repoUrl}',
                      );
                    },
                    icon: const Icon(Icons.share_rounded, size: 18),
                    label: const Text('Share Poster Card'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}
