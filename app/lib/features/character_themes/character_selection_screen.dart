// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'dart:async';
import '../../core/logic/nav_logic.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/theme/theme_models.dart';
import '../../core/widgets/kadak_neon_button.dart';

/// v3.4.0 CHOOSE YOUR EXPERIENCE — character theme selection.
/// 5-card carousel: Default Kadak + 4 characters. Page badalna sirf
/// preview hai; Select dabane par theme apply + persist hota hai.
class CharacterSelectionScreen extends ConsumerStatefulWidget {
  const CharacterSelectionScreen({super.key});

  @override
  ConsumerState<CharacterSelectionScreen> createState() =>
      _CharacterSelectionScreenState();
}

class _CharacterSelectionScreenState
    extends ConsumerState<CharacterSelectionScreen> {
  late final PageController _controller;
  int _page = 0;
  bool _intro = false;
  bool _busy = false;
  Completer<void>? _introDone;

  static const _options = <CharacterThemeId?>[
    null,
    CharacterThemeId.purpleGirl,
    CharacterThemeId.redGirl,
    CharacterThemeId.whiteSilver,
    CharacterThemeId.bluePurple,
  ];

  @override
  void initState() {
    super.initState();
    final current = ref.read(settingsProvider).theme.characterTheme;
    _page = _options.indexOf(current).clamp(0, 4);
    _controller = PageController(viewportFraction: 0.78, initialPage: _page);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _select(CharacterThemeId? id) async {
    // CODEX QA: double-tap / intro ke beech dobara tap se do baar
    // navigate (pop ke upar pop) ho sakta tha — ek hi baar chalega.
    if (_busy) return;
    _busy = true;
    final settings = ref.read(settingsProvider.notifier);
    final config = ref.read(settingsProvider).theme;
    final next = config.copyWith(
      characterTheme: () => id,
      characterThemeChosen: true,
      themeMode: id == null
          ? config.themeMode
          : id.defaultBrightness == Brightness.light
          ? ThemeModeChoice.light
          : ThemeModeChoice.dark,
    );
    await settings.updateTheme(next);
    // Spec §5.2: persist ke saath cloud sync bhi (logged-out par no-op).
    unawaited(ref.read(authProvider.notifier).syncThemeToCloud(next));
    if (!mounted) return;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (id != null && !reduceMotion) {
      setState(() => _intro = true);
      _introDone = Completer<void>();
      // Tap-to-skip asal mein wait khatm kare, sirf overlay na chhupaye.
      await Future.any([
        Future<void>.delayed(const Duration(milliseconds: 900)),
        _introDone!.future,
      ]);
      if (!mounted) return;
    }
    if (Navigator.of(context).canPop()) {
      context.pop();
    } else {
      context.go(kadakStartupRouteForIndex(next.startupTabIndex));
    }
  }

  /// Back = bina badle wapas. CODEX QA: pehle back current theme ko
  /// dobara select karta tha — themeMode default par reset + intro
  /// dobara. First-run (pop nahi ho sakta) mein back = skip/Default.
  void _back() {
    if (_busy) return;
    if (Navigator.of(context).canPop()) {
      context.pop();
    } else {
      _select(null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final selected = _options[_page];
    final preview = selected == null
        ? null
        : paletteForCharacter(selected, selected.defaultBrightness);
    final bg = preview?.palette.bgTop ?? t.bgTop;
    return PopScope(
      canPop: Navigator.of(context).canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        body: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [bg, preview?.palette.bgBottom ?? t.bgBottom],
            ),
          ),
          child: SafeArea(
            child: Stack(
              children: [
                Column(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        icon: Icon(
                          Icons.arrow_back_rounded,
                          color: preview?.palette.textPrimary ?? t.textPrimary,
                        ),
                        tooltip: 'Back',
                        onPressed: _back,
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            Text(
                              'KADAKSTORE EXPERIENCE',
                              style: TextStyle(
                                color:
                                    preview?.palette.textSecondary ??
                                    t.textSecondary,
                                letterSpacing: 3,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                              ),
                              child: Text(
                                'CHOOSE YOUR EXPERIENCE',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color:
                                      preview?.palette.textPrimary ??
                                      t.textPrimary,
                                  fontSize: 30,
                                  fontWeight: FontWeight.w900,
                                  height: 1.1,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                              ),
                              child: Text(
                                'Your store. Your style. Your character.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color:
                                      preview?.palette.textSecondary ??
                                      t.textSecondary,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              height: (MediaQuery.sizeOf(context).height * 0.54)
                                  .clamp(340.0, 560.0),
                              child: PageView.builder(
                                controller: _controller,
                                itemCount: _options.length,
                                onPageChanged: (i) => setState(() => _page = i),
                                itemBuilder: (context, i) {
                                  final id = _options[i];
                                  final active =
                                      ref
                                          .watch(settingsProvider)
                                          .theme
                                          .characterTheme ==
                                      id;
                                  return AnimatedScale(
                                    scale: i == _page ? 1 : 0.92,
                                    duration: const Duration(milliseconds: 250),
                                    child: AnimatedOpacity(
                                      opacity: i == _page ? 1 : 0.55,
                                      duration: const Duration(
                                        milliseconds: 250,
                                      ),
                                      child: _CharacterCard(
                                        id: id,
                                        active: active,
                                        onTap: () => _controller.animateToPage(
                                          i,
                                          duration: const Duration(
                                            milliseconds: 300,
                                          ),
                                          curve: Curves.easeOutCubic,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _options.length; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: i == _page ? 26 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: i == _page
                                  ? (_options[i]?.glow ?? t.primary)
                                  : t.border,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                      child: SizedBox(
                        width: double.infinity,
                        child: KadakNeonButton(
                          label: selected == null
                              ? 'Default Kadak Rakho'
                              : 'Yehi Style Lagao — ${selected.displayName}',
                          icon: Icons.auto_awesome_rounded,
                          variant: KadakNeonButtonVariant.premiumCta,
                          onPressed: () => _select(selected),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _select(null),
                      child: Text(
                        'Default Kadak Rakho',
                        style: TextStyle(
                          color:
                              preview?.palette.textSecondary ?? t.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
                if (_intro && selected != null)
                  Positioned.fill(
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _intro = false);
                        if (!(_introDone?.isCompleted ?? true)) {
                          _introDone!.complete();
                        }
                      },
                      child: Container(
                        color: Colors.black.withValues(alpha: 0.55),
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0.9, end: 1),
                              duration: const Duration(milliseconds: 700),
                              curve: Curves.easeOutCubic,
                              builder: (context, scale, child) =>
                                  Transform.scale(scale: scale, child: child),
                              child: Container(
                                width: 220,
                                height: 300,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(28),
                                  border: Border.all(
                                    color: selected.glow,
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: selected.glow.withValues(
                                        alpha: 0.6,
                                      ),
                                      blurRadius: 40,
                                    ),
                                  ],
                                  image: DecorationImage(
                                    image: ResizeImage(
                                      AssetImage(selected.artAsset),
                                      width: 440,
                                    ),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              selected.displayName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 30,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              selected.greeting,
                              style: const TextStyle(color: Colors.white70),
                            ),
                          ],
                        ),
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

class _CharacterCard extends StatelessWidget {
  final CharacterThemeId? id;
  final bool active;
  final VoidCallback onTap;
  const _CharacterCard({
    required this.id,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final palette = id == null
        ? null
        : paletteForCharacter(id!, id!.defaultBrightness).palette;
    final name = id?.displayName ?? 'Default Kadak';
    final tagline = id?.tagline ?? 'Neon Lime • Original Kadak Style';
    return Semantics(
      button: true,
      label: '$name theme, page ${(id?.index ?? -1) + 2} of 5',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: palette?.surface ?? t.surface,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: active
                  ? (id?.glow ?? t.primary)
                  : (palette?.border ?? t.border),
              width: active ? 2.4 : 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: (id?.glow ?? t.primary).withValues(alpha: 0.35),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (id != null)
                      Image.asset(
                        id!.artAsset,
                        fit: BoxFit.cover,
                        alignment: Alignment.topCenter,
                        cacheWidth: 540,
                      )
                    else
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [t.bgTop, t.bgBottom],
                          ),
                        ),
                        child: Center(
                          child: Icon(
                            Icons.bolt_rounded,
                            size: 96,
                            color: t.primary,
                          ),
                        ),
                      ),
                    Positioned(
                      top: 14,
                      left: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          id?.number ?? '★',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    if (active)
                      Positioned(
                        top: 14,
                        right: 14,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: id?.glow ?? t.primary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette?.textPrimary ?? t.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tagline,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette?.textSecondary ?? t.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (final c in [
                          palette?.primary ?? t.primary,
                          palette?.secondary ?? t.secondary,
                          palette?.accent ?? t.accent,
                        ])
                          Container(
                            width: 22,
                            height: 22,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              color: c,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: palette?.border ?? t.border,
                              ),
                            ),
                          ),
                        if (active)
                          Expanded(
                            child: Text(
                              'Selected ✓',
                              textAlign: TextAlign.end,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: id?.glow ?? t.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                      ],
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
