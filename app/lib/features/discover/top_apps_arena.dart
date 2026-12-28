// "Today's Top Apps" Award Arena (v3.10.0) — winter gaming arena
// podium: centre #1 gold (crown + laurel), left #2 silver,
// right #3 bronze, neeche #4-#10 frosted list.
//
// Ranking `top_apps_logic.dart` se aati hai: asal signals + date-seed
// rotation, roz khud update. Fake download counts kabhi nahi —
// metric label wahi jo asal hai (GitHub stars / featured / naya).
//
// Award animation ~2.8s sirf pehli baar (session flag), har scroll
// par repeat nahi. Reduced-motion par sab kuch seedha jagah par.
import 'dart:math' as math;
import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/logic/top_apps_logic.dart';
import '../../core/models/models.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/widgets/app_icon_avatar.dart';
import '../../core/winter/winter_snow.dart';
import '../../core/logic/app_icon_logic.dart';

/// Session mein ek hi baar award animation — scroll karke wapas
/// aane par dobara nahi chalegi.
bool _arenaAnimationPlayed = false;

class TopAppsArena extends StatefulWidget {
  final List<StoreApp> apps;
  final List<String> trendingIds;
  final List<String> dailyRadarIds;

  /// v3.15.0 daily trending crown: website catalog ka aaj ka
  /// top-3 (rank order) + tareekh. Today podium isi se banta hai
  /// jab tareekh aaj ki ho; warna purani ranking.
  final List<String> trendingTop3Slugs;
  final String? trendingDate;
  final Set<String> favoriteIds;
  final Set<String> installedIds;
  final void Function(StoreApp app) onAppTap;

  const TopAppsArena({
    super.key,
    required this.apps,
    required this.trendingIds,
    required this.dailyRadarIds,
    this.trendingTop3Slugs = const [],
    this.trendingDate,
    required this.favoriteIds,
    required this.installedIds,
    required this.onAppTap,
  });

  @override
  State<TopAppsArena> createState() => _TopAppsArenaState();
}

class _TopAppsArenaState extends State<TopAppsArena>
    with SingleTickerProviderStateMixin {
  TopAppsWindow _window = TopAppsWindow.today;
  late final AnimationController _award;

  @override
  void initState() {
    super.initState();
    _award = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) || _arenaAnimationPlayed) {
      _award.value = 1;
    } else if (!_award.isAnimating && _award.value == 0) {
      _arenaAnimationPlayed = true;
      _award.forward();
    }
  }

  @override
  void dispose() {
    _award.dispose();
    super.dispose();
  }

  List<RankedTopApp> _ranked(TopAppsWindow window) => rankTopApps(
    apps: widget.apps,
    window: window,
    trendingIds: widget.trendingIds,
    dailyRadarIds: widget.dailyRadarIds,
    favoriteIds: widget.favoriteIds,
    installedIds: widget.installedIds,
    trendingTop3Slugs: widget.trendingTop3Slugs,
    trendingDate: widget.trendingDate,
  );

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final ranked = _ranked(_window);
    if (ranked.length < 3) return const SizedBox.shrink();
    final podium = ranked.take(3).toList();
    final rest = ranked.skip(3).take(7).toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.emoji_events_rounded,
                color: const Color(0xFFFFC94D),
                size: 26,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Today's Top Apps",
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      "Today's most trending & loved apps on Kadak Store",
                      style: TextStyle(
                        color: tokens.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Tabs: har window ka asal date-window logic hai
          // (Today/Week/Month/All-Time sab real signals se).
          Row(
            children: [
              for (final w in TopAppsWindow.values) ...[
                Expanded(
                  child: _ArenaTab(
                    label: w.label,
                    selected: _window == w,
                    onTap: () => setState(() => _window = w),
                  ),
                ),
                if (w != TopAppsWindow.values.last) const SizedBox(width: 6),
              ],
            ],
          ),
          const SizedBox(height: 10),
          SnowCap(
            enabled: tokens.isWinter,
            seed: 11,
            child: _ArenaStage(
              podium: podium,
              award: _award,
              onAppTap: widget.onAppTap,
            ),
          ),
          if (rest.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final r in rest)
              _FrostedRankRow(ranked: r, onTap: () => widget.onAppTap(r.app)),
          ],
          const SizedBox(height: 8),
          _WeekCard(onTap: () => _showWeekSheet(context)),
          const SizedBox(height: 4),
          Text(
            _window == TopAppsWindow.today &&
                    widget.trendingTop3Slugs.length >= 3 &&
                    isTrendingDateToday(widget.trendingDate, DateTime.now())
                ? 'Aaj ka crown website (techkadak.co.in) ke daily '
                      'trending se hai — roz naya top-3 khud aa jata hai.'
                : 'Ranking asal signals se: GitHub stars, trending, naye apps '
                      'aur tumhare bookmarks — roz khud update hoti hai.',
            style: TextStyle(color: tokens.textSecondary, fontSize: 11),
          ),
        ],
      ),
    );
  }

  void _showWeekSheet(BuildContext context) {
    final week = _ranked(TopAppsWindow.week);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Top Apps of the Week',
                style: Theme.of(
                  ctx,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              Text(
                'Is hafte ke asal signals se — hafte bhar ek hi snapshot, '
                'Monday ko khud naya.',
                style: TextStyle(color: ctx.tokens.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final r in week)
                      _FrostedRankRow(
                        ranked: r,
                        onTap: () {
                          Navigator.pop(ctx);
                          widget.onAppTap(r.app);
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArenaTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _ArenaTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Semantics(
      button: true,
      selected: selected,
      label: '$label ranking',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: selected
                ? tokens.accent.withValues(alpha: 0.9)
                : tokens.surface.withValues(alpha: 0.72),
            border: Border.all(color: selected ? tokens.accent : tokens.border),
          ),
          child: Text(
            label,
            maxLines: 1,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: selected ? const Color(0xFF07182B) : tokens.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Arena stage: winter gaming arena, stage lights, snow, podium.
class _ArenaStage extends StatelessWidget {
  final List<RankedTopApp> podium; // rank order 1,2,3
  final Animation<double> award;
  final void Function(StoreApp app) onAppTap;

  const _ArenaStage({
    required this.podium,
    required this.award,
    required this.onAppTap,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0B2542), Color(0xFF07182B)],
          ),
          border: Border.fromBorderSide(BorderSide(color: Color(0x668BE6FF))),
        ),
        child: AnimatedBuilder(
          animation: award,
          builder: (context, _) {
            final t = award.value;
            double seg(double a, double b) =>
                Curves.easeOutCubic.transform(((t - a) / (b - a)).clamp(0, 1));
            return Stack(
              children: [
                // Stage lights + arena snow + sparkle (ek hi painter).
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _ArenaBackdropPainter(
                        lights: seg(0, 0.3),
                        sparkle: seg(0.72, 1),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 14, 10, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // Left #2 silver, centre #1 gold, right #3 bronze.
                      Expanded(
                        flex: 10,
                        child: _PodiumColumn(
                          ranked: podium[1],
                          rise: seg(0.15, 0.5),
                          crown: 0,
                          onTap: () => onAppTap(podium[1].app),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        flex: 12,
                        child: _PodiumColumn(
                          ranked: podium[0],
                          rise: seg(0.45, 0.82),
                          crown: seg(0.7, 0.97),
                          onTap: () => onAppTap(podium[0].app),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        flex: 10,
                        child: _PodiumColumn(
                          ranked: podium[2],
                          rise: seg(0.3, 0.65),
                          crown: 0,
                          onTap: () => onAppTap(podium[2].app),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PodiumColumn extends StatelessWidget {
  final RankedTopApp ranked;
  final double rise; // 0..1 podium uthna
  final double crown; // 0..1 crown utarna (sirf #1)
  final VoidCallback onTap;

  const _PodiumColumn({
    required this.ranked,
    required this.rise,
    required this.crown,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final app = ranked.app;
    final rank = ranked.rank;
    final isGold = rank == 1;
    final metal = switch (rank) {
      1 => const [Color(0xFFFFE08A), Color(0xFFF5B921), Color(0xFFB97E0A)],
      2 => const [Color(0xFFF2F6FA), Color(0xFFB9C7D6), Color(0xFF7E93A8)],
      _ => const [Color(0xFFF0B27A), Color(0xFFC97B3D), Color(0xFF8A4E1F)],
    };
    final podiumHeight = switch (rank) {
      1 => 96.0,
      2 => 70.0,
      _ => 54.0,
    };
    final iconSize = isGold ? 62.0 : 50.0;

    return Semantics(
      button: true,
      label:
          'Rank $rank, ${app.name}, ${app.categoryLabel ?? app.category}, '
          '${ranked.metricLabel}',
      child: GestureDetector(
        onTap: onTap,
        child: Opacity(
          opacity: rise.clamp(0, 1),
          child: Transform.translate(
            offset: Offset(0, (1 - rise) * 44),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isGold)
                  Transform.translate(
                    offset: Offset(0, (1 - crown) * -26),
                    child: Opacity(
                      opacity: crown.clamp(0, 1),
                      child: const SizedBox(
                        width: 44,
                        height: 34,
                        child: CustomPaint(painter: _CrownPainter()),
                      ),
                    ),
                  )
                else
                  const SizedBox(height: 34),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    if (isGold) ...[
                      Positioned(
                        left: 0,
                        child: Transform.rotate(
                          angle: -0.5,
                          child: const Icon(
                            Icons.eco_rounded,
                            color: Color(0xFFA7F000),
                            size: 22,
                          ),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        child: Transform.rotate(
                          angle: 0.5,
                          child: const Icon(
                            Icons.eco_rounded,
                            color: Color(0xFFA7F000),
                            size: 22,
                          ),
                        ),
                      ),
                    ],
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: metal),
                        boxShadow: [
                          BoxShadow(
                            color: metal[1].withValues(alpha: 0.55),
                            blurRadius: isGold ? 18 : 10,
                          ),
                        ],
                      ),
                      child: AppIconAvatar(
                        imageUrl: app.iconUrl,
                        fallbackUrls: appIconFallbackUrls(app),
                        name: app.name,
                        emoji: app.emoji,
                        size: iconSize,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  app.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFFF5FAFF),
                    fontSize: isGold ? 14.5 : 12.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  app.categoryLabel ?? app.category,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFBBD0E5),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  ranked.metricLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: metal[0],
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                // Podium block — rank height + number dono se padha
                // jaata hai, sirf rang se nahi.
                Container(
                  height: podiumHeight,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: metal,
                    ),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 6),
                      // Podium par jami barf ki patli parat.
                      Container(
                        height: 5,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5FBFF),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            '#$rank',
                            style: TextStyle(
                              color: const Color(0xFF07182B),
                              fontSize: isGold ? 30 : 24,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Stage light beams + arena ke andar halki barf + jeet par sparkle.
class _ArenaBackdropPainter extends CustomPainter {
  final double lights; // 0..1
  final double sparkle; // 0..1
  const _ArenaBackdropPainter({required this.lights, required this.sparkle});

  @override
  void paint(Canvas canvas, Size size) {
    // Do stage-light beams upar ke konon se centre ki taraf.
    for (final fromLeft in [true, false]) {
      final origin = Offset(fromLeft ? 18 : size.width - 18, 0);
      final target = Offset(size.width / 2, size.height * 0.72);
      final beam = Path()
        ..moveTo(origin.dx, origin.dy)
        ..lineTo(target.dx - size.width * 0.20, target.dy)
        ..lineTo(target.dx + size.width * 0.20, target.dy)
        ..close();
      canvas.drawPath(
        beam,
        Paint()
          ..shader = ui.Gradient.linear(origin, target, [
            const Color(0xFF8BE6FF).withValues(alpha: 0.20 * lights),
            const Color(0xFF8BE6FF).withValues(alpha: 0),
          ]),
      );
      canvas.drawCircle(
        origin + const Offset(0, 6),
        5,
        Paint()
          ..color = const Color(0xFFF5FBFF).withValues(alpha: 0.9 * lights),
      );
    }
    // Arena snow: fixed seed wale static dots (global snowfall alag
    // se girti hai jab winter theme on ho).
    final rng = math.Random(42);
    final snow = Paint()..color = const Color(0xFFF5FBFF);
    for (var i = 0; i < 46; i++) {
      snow.color = const Color(
        0xFFF5FBFF,
      ).withValues(alpha: 0.14 + rng.nextDouble() * 0.4);
      canvas.drawCircle(
        Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
        0.8 + rng.nextDouble() * 1.8,
        snow,
      );
    }
    if (sparkle <= 0) return;
    // Sparkle: #1 ke aas-paas sunehri chamak.
    final srng = math.Random(7);
    final star = Paint()
      ..color = const Color(0xFFFFE08A).withValues(alpha: 0.9 * sparkle)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 14; i++) {
      final cx = size.width * (0.30 + srng.nextDouble() * 0.40);
      final cy = size.height * (0.06 + srng.nextDouble() * 0.42);
      final r = (3 + srng.nextDouble() * 5) * sparkle;
      canvas.drawLine(Offset(cx - r, cy), Offset(cx + r, cy), star);
      canvas.drawLine(Offset(cx, cy - r), Offset(cx, cy + r), star);
    }
  }

  @override
  bool shouldRepaint(_ArenaBackdropPainter old) =>
      old.lights != lights || old.sparkle != sparkle;
}

/// #4-#10 frosted row. Glass pattern: translucent tint fill +
/// hairline border; har row par alag backdrop-blur nahi (scroll
/// performance) — blur sirf bade panel tak seemit rakha hai.
class _FrostedRankRow extends StatelessWidget {
  final RankedTopApp ranked;
  final VoidCallback onTap;
  const _FrostedRankRow({required this.ranked, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final app = ranked.app;
    final medal = switch (ranked.rank) {
      1 => const Color(0xFFF5B921),
      2 => const Color(0xFFB9C7D6),
      3 => const Color(0xFFC97B3D),
      _ => tokens.primary,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Semantics(
        button: true,
        label: 'Rank ${ranked.rank}, ${app.name}, ${ranked.metricLabel}',
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: tokens.surface.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: tokens.border),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 34,
                  child: Text(
                    '#${ranked.rank}',
                    style: TextStyle(
                      color: medal,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                AppIconAvatar(
                  imageUrl: app.iconUrl,
                  fallbackUrls: appIconFallbackUrls(app),
                  name: app.name,
                  emoji: app.emoji,
                  size: 38,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        app.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        app.categoryLabel ?? app.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: tokens.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    ranked.metricLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      color: tokens.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WeekCard extends StatelessWidget {
  final VoidCallback onTap;
  const _WeekCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Semantics(
      button: true,
      label: 'Top Apps of the Week kholo',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                tokens.primary.withValues(alpha: 0.22),
                tokens.surface.withValues(alpha: 0.72),
              ],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: tokens.border),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.calendar_month_rounded,
                color: Color(0xFF65D9FF),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Top Apps of the Week',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      'Is hafte ki asal ranking dekho',
                      style: TextStyle(fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 15,
                color: tokens.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sunehra crown — code-bana, koi asset nahi.
class _CrownPainter extends CustomPainter {
  const _CrownPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.06, h * 0.92)
      ..lineTo(w * 0.02, h * 0.30)
      ..lineTo(w * 0.28, h * 0.55)
      ..lineTo(w * 0.50, h * 0.12)
      ..lineTo(w * 0.72, h * 0.55)
      ..lineTo(w * 0.98, h * 0.30)
      ..lineTo(w * 0.94, h * 0.92)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFE08A), Color(0xFFF5B921)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0xFFB97E0A),
    );
    final jewel = Paint()..color = const Color(0xFF65D9FF);
    for (final x in [0.04, 0.50, 0.96]) {
      canvas.drawCircle(Offset(w * x, h * (x == 0.50 ? 0.10 : 0.26)), 3, jewel);
    }
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.72),
      3.4,
      Paint()..color = const Color(0xFFA7F000),
    );
  }

  @override
  bool shouldRepaint(_CrownPainter old) => false;
}
