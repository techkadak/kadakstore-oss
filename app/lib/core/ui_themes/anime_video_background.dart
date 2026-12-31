import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../theme/premium_design.dart';

/// v3.24.0 Anime video themes: Rohit ki di hui poori video
/// background mein loop chalti hai (asal 720x1280 quality,
/// compress nahi ki gayi — Rohit ka order: "video full daalna
/// hai, Full HD hona chahiye", size jitna bhi ho).
///
/// Ek hi player poori app ke peeche (MaterialApp builder mein)
/// rehta hai, isliye har screen par video dikhti hai aur dusra
/// player kabhi nahi banta. Sound Appearance > Anime Themes
/// mein on/off hota hai, pasand restart ke baad bhi rehti hai.
class AnimeAmbient {
  AnimeAmbient._();

  /// Chalti video ka abhi ka mukhya rang. Transparent ambient
  /// cards (KadakSurface) isse sunte hain — rang badalte hi
  /// card ka tint dheere se usi rang mein dhal jata hai,
  /// ambient combination lights wala feel.
  static final ValueNotifier<Color> color =
      ValueNotifier<Color>(const Color(0xFF6C3BFF));
}

class AnimeVideoBackground extends StatefulWidget {
  final PremiumColorTheme theme;
  final bool soundOn;
  final Widget child;
  const AnimeVideoBackground({
    super.key,
    required this.theme,
    required this.soundOn,
    required this.child,
  });

  @override
  State<AnimeVideoBackground> createState() => _AnimeVideoBackgroundState();
}

class _AnimeVideoBackgroundState extends State<AnimeVideoBackground>
    with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  Timer? _ambientTimer;
  int _ambientIndex = 0;
  bool _fading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  @override
  void didUpdateWidget(AnimeVideoBackground old) {
    super.didUpdateWidget(old);
    if (old.theme != widget.theme) {
      _start();
    } else if (old.soundOn != widget.soundOn) {
      _controller?.setVolume(widget.soundOn ? 0.7 : 0);
    }
  }

  Future<void> _start() async {
    _ambientTimer?.cancel();
    final old = _controller;
    _controller = null;
    _fading = false;
    final asset = widget.theme.animeVideoAsset;
    final colors = widget.theme.ambientColors;
    _ambientIndex = 0;
    if (colors.isNotEmpty) AnimeAmbient.color.value = colors.first;
    // Ambient rang har 3 second mein video ke agle mukhya rang
    // par jata hai; card AnimatedContainer se smooth dhalta hai.
    _ambientTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (colors.length < 2) return;
      _ambientIndex = (_ambientIndex + 1) % colors.length;
      AnimeAmbient.color.value = colors[_ambientIndex];
    });
    if (asset == null) {
      await old?.dispose();
      if (mounted) setState(() {});
      return;
    }
    final controller = VideoPlayerController.asset(asset);
    _controller = controller;
    controller.addListener(_onTick);
    try {
      await controller.initialize();
      if (!mounted || _controller != controller) {
        await controller.dispose();
        return;
      }
      await controller.setLooping(true);
      await controller.setVolume(widget.soundOn ? 0.7 : 0);
      await controller.play();
    } catch (_) {
      // Video na chale to theme ka gradient background hi dikhega,
      // app kabhi blank ya atki nahi rahegi.
    }
    await old?.dispose();
    if (mounted) setState(() {});
  }

  /// Loop jump wali videos mein aakhir par halka fade, taaki
  /// dobara shuru hona jhatke se na dikhe. Video kaati nahi
  /// gayi hai — poori chalti hai, sirf roshni dhalti hai.
  void _onTick() {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    final remaining = c.value.duration - c.value.position;
    final fading = remaining < const Duration(milliseconds: 650);
    if (fading != _fading && mounted) {
      setState(() => _fading = fading);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    if (state == AppLifecycleState.resumed) {
      c.play();
    } else {
      c.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ambientTimer?.cancel();
    _controller?.removeListener(_onTick);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final c = _controller;
    final ready = c != null && c.value.isInitialized;
    final light = theme == PremiumColorTheme.animeTokyoGhoulRize;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Video load hone tak theme gradient — blank kabhi nahi.
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: theme.gradientColors,
            ),
          ),
        ),
        if (ready)
          AnimatedOpacity(
            opacity: _fading ? 0.35 : 1,
            duration: const Duration(milliseconds: 600),
            child: FittedBox(
              fit: BoxFit.cover,
              clipBehavior: Clip.hardEdge,
              child: SizedBox(
                width: c.value.size.width,
                height: c.value.size.height,
                child: VideoPlayer(c),
              ),
            ),
          ),
        // Padhne ke liye overlay: dark themes par kaala, light
        // Tokyo Ghoul par safed — app ke naam hamesha padhe jayein.
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                (light ? Colors.white : Colors.black)
                    .withValues(alpha: theme.videoOverlayAlpha * 0.75),
                (light ? Colors.white : Colors.black)
                    .withValues(alpha: theme.videoOverlayAlpha),
              ],
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}
