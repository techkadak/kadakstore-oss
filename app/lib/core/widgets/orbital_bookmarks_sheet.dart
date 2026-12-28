import 'dart:async';
import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../animations/kadak_motion_tokens.dart';
import '../models/models.dart';
import '../theme/kadak_theme.dart';
import 'app_icon_avatar.dart';
import '../logic/app_icon_logic.dart';

// Video 3: Blinking Cursor Typewriter Tagline Switcher
class TypewriterTagline extends StatefulWidget {
  final List<String> lines;
  final TextStyle? style;

  const TypewriterTagline({super.key, required this.lines, this.style});

  @override
  State<TypewriterTagline> createState() => _TypewriterTaglineState();
}

class _TypewriterTaglineState extends State<TypewriterTagline> {
  Timer? _timer;
  int _lineIdx = 0;
  int _charIdx = 0;
  bool _deleting = false;
  bool _cursorOn = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Hidden tab (TickerMode off) or reduced motion: no 70ms timer
    // rebuilding text forever; show the full line statically instead.
    final shouldRun =
        !KadakMotion.isReducedMotion(context) &&
        TickerMode.valuesOf(context).enabled;
    if (shouldRun && _timer == null) {
      _timer = Timer.periodic(const Duration(milliseconds: 70), _tick);
    } else if (!shouldRun && _timer != null) {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _tick(Timer t) {
    if (!mounted || widget.lines.isEmpty) return;
    final current = widget.lines[_lineIdx % widget.lines.length];
    setState(() {
      if (t.tick % 6 == 0) _cursorOn = !_cursorOn;
      if (!_deleting) {
        if (_charIdx < current.length) {
          _charIdx++;
        } else if (t.tick % 18 == 0) {
          _deleting = true;
        }
      } else {
        if (_charIdx > 0) {
          _charIdx--;
        } else {
          _deleting = false;
          _lineIdx = (_lineIdx + 1) % widget.lines.length;
        }
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.lines.isEmpty) return const SizedBox.shrink();
    final full = widget.lines[_lineIdx % widget.lines.length];
    if (_timer == null) {
      return Text(
        full,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: widget.style,
      );
    }
    final shown = full.substring(0, _charIdx.clamp(0, full.length));
    return Text(
      '$shown${_cursorOn ? '_' : ' '}',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: widget.style,
    );
  }
}

// Video 3: Orbital Bookmark Vault & Spinning App Rings Sheet
Future<void> showOrbitalBookmarkVaultSheet(
  BuildContext context,
  List<StoreApp> savedApps,
  List<StoreApp> fallbackApps,
) async {
  final ringApps = (savedApps.isNotEmpty ? savedApps : fallbackApps)
      .take(6)
      .toList();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) =>
        _OrbitalBookmarkSheet(savedCount: savedApps.length, apps: ringApps),
  );
}

class _OrbitalBookmarkSheet extends StatefulWidget {
  final int savedCount;
  final List<StoreApp> apps;
  const _OrbitalBookmarkSheet({required this.savedCount, required this.apps});

  @override
  State<_OrbitalBookmarkSheet> createState() => _OrbitalBookmarkSheetState();
}

class _OrbitalBookmarkSheetState extends State<_OrbitalBookmarkSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    KadakMotion.syncRepeat(_ctrl, context);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 26),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: tokens.border,
          width: tokens.neoBrutalist ? 2.0 : 1.2,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 230,
            width: 230,
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (_, _) {
                final angle = KadakMotion.isReducedMotion(context)
                    ? 0.0
                    : _ctrl.value * 2 * math.pi;
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(220, 220),
                      painter: _ConcentricOrbitsPainter(color: tokens.border),
                    ),
                    // Center tilting Bookmark Pocket
                    Transform.rotate(
                      angle: math.sin(angle * 2) * 0.14,
                      child: Container(
                        width: 68,
                        height: 80,
                        decoration: BoxDecoration(
                          color: tokens.surfaceAlt,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: tokens.primary.withValues(alpha: 0.55),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: tokens.primary.withValues(alpha: 0.15),
                              blurRadius: 18,
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.bookmark_rounded,
                          size: 34,
                          color: tokens.primary,
                        ),
                      ),
                    ),
                    // Orbiting OSS App Icons
                    for (var i = 0; i < widget.apps.length; i++)
                      Transform.translate(
                        offset: Offset(
                          math.cos(
                                angle + (i * 2 * math.pi / widget.apps.length),
                              ) *
                              (i.isEven ? 88 : 66),
                          math.sin(
                                angle + (i * 2 * math.pi / widget.apps.length),
                              ) *
                              (i.isEven ? 88 : 66),
                        ),
                        child: GestureDetector(
                          onTap: () {
                            Navigator.pop(context);
                            context.push(
                              '/app/${widget.apps[i].id}',
                              extra: widget.apps[i],
                            );
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: tokens.border,
                                width: 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.25),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                            child: AppIconAvatar(
                              imageUrl: widget.apps[i].iconUrl,
                              fallbackUrls: appIconFallbackUrls(widget.apps[i]),
                              name: widget.apps[i].name,
                              size: 36,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Text(
            widget.savedCount > 0
                ? '${widget.savedCount} Saved in Orbital Vault'
                : 'Orbital App Vault',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          TypewriterTagline(
            lines: const [
              'A new home for your open-source finds',
              'Tap any orbiting app to inspect & install',
              // Phase 9 QA: cloud sync sirf signed-in par hota hai,
              // bina shart ka daava nakli tha.
              'Saved apps ek tap mein kholo',
            ],
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done Exploring Orbit'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConcentricOrbitsPainter extends CustomPainter {
  final Color color;
  const _ConcentricOrbitsPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final paint = Paint()
      ..color = color.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(center, 58, paint);
    canvas.drawCircle(center, 82, paint);
    canvas.drawCircle(
      center,
      106,
      paint..color = color.withValues(alpha: 0.22),
    );
  }

  @override
  bool shouldRepaint(covariant _ConcentricOrbitsPainter oldDelegate) =>
      oldDelegate.color != color;
}
