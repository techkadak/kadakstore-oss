import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// v3.3.0: har category mein 15 selectable animation.
/// Har style asal transform se render hota hai (fade/slide/scale/
/// rotate/flip/bounce/elastic/glow/shimmer/wave/pulse/shake/swing/
/// spiral/morph) — sirf naam ki list nahi hai.
enum KadakAnimCategory {
  card('Card'),
  neonUi('Neon UI'),
  themeEffect('Theme Effect'),
  download('Download'),
  refresh('Refresh'),
  navigation('Navigation'),
  homeUi('Home UI'),
  profile('Profile'),
  rgbCard('RGB Card'),
  headline('Headline'),
  search('Search'),
  loading('Loading'),
  popup('Popup'),
  background('Background');

  final String label;
  const KadakAnimCategory(this.label);
}

const Map<KadakAnimCategory, List<String>> kadakAnimationCatalog = {
  KadakAnimCategory.card: [
    'Wallet Fan',
    'Stack Swipe',
    'Scatter Grid',
    'Diagonal Cascade',
    '3D Flip',
    'Cube Rotate',
    'Neon Trace',
    'Orbit Sparkle',
    'Morph Expand',
    '3D Tilt',
    'Elastic Pop',
    'Glass Reveal',
    'Parallax Lift',
    'Shimmer Sweep',
    'Spring Settle',
  ],
  KadakAnimCategory.neonUi: [
    'Neon Pulse',
    'Trace Border',
    'Glow Breath',
    'Laser Sweep',
    'Cyber Flicker',
    'Halo Ring',
    'Gradient Flow',
    'Spark Trail',
    'Tube Light',
    'Plasma Edge',
    'Ion Charge',
    'Retro Grid Glow',
    'Aurora Neon',
    'Strobe Soft',
    'Lime Surge',
  ],
  KadakAnimCategory.themeEffect: [
    'Liquid Morph',
    'Aurora Flow',
    'Glass Reveal',
    'Particle Burst',
    'Magnetic Hover',
    'Parallax Depth',
    'Smooth Slide',
    'Elastic Bounce',
    'Shimmer Sweep',
    'Neon Pulse',
    'Frost Fade',
    'Cinema Zoom',
    'Wave Wash',
    'Ink Spread',
    'Prism Shift',
  ],
  KadakAnimCategory.download: [
    'Liquid Wave',
    'Neon Pulse Bar',
    'Orbital Radar',
    'Pixel Equalizer',
    'DNA Helix',
    'Nitro Gauge',
    'Kinetic Dots',
    'Data Beam',
    'Silk Ribbon',
    'Rocket Thrust',
    'Brutalist Ink',
    'Pulse EKG',
    'Ring Fill',
    'Wave Tank',
    'Comet Trail',
  ],
  KadakAnimCategory.refresh: [
    'Elastic Pill',
    'Wave Ring',
    'Glow Spinner',
    'Bounce Dots',
    'Orbit Pull',
    'Liquid Drop',
    'Spring Stretch',
    'Neon Arc',
    'Particle Swirl',
    'Jelly Squash',
    'Radar Sweep',
    'Comet Loop',
    'Glass Ripple',
    'Pulse Ring',
    'Rocket Pull',
  ],
  // v3.9.0: pehle 8 naam naye nav designs se match, baaki animation naam.
  KadakAnimCategory.navigation: [
    'Homebar Circle',
    'Expanding Pill',
    'Blue Glass Glow',
    'Liquid Capsule',
    'Neon Bubble',
    'Frosted Dock',
    'Aurora Pill',
    'Glass Dot',
    'Glass Lens',
    'Hop Indicator',
    'Name Pill',
    'Rising Bump',
    'Fan Menu',
    'Bounce Slide',
    'Spring Glide',
  ],
  KadakAnimCategory.homeUi: [
    'Stagger Rise',
    'Hero Zoom',
    'Cascade Fade',
    'Bento Pop',
    'Parallax Hero',
    'Elastic Tiles',
    'Glass Sections',
    'Wave Entry',
    'Flip Sections',
    'Slide Rail',
    'Glow Headers',
    'Spring Grid',
    'Morph Banner',
    'Shimmer Rows',
    'Orbit Chips',
  ],
  KadakAnimCategory.profile: [
    'Avatar Ring',
    'Halo Spin',
    'Badge Pop',
    'Card Flip',
    'Glow Frame',
    'Orbit Icons',
    'Elastic Avatar',
    'Shimmer Name',
    'Wave Banner',
    'Pulse Status',
    'Tilt Card',
    'Glass Profile',
    'Spark Crown',
    'Morph Header',
    'Spring Stats',
  ],
  KadakAnimCategory.rgbCard: [
    'RGB Border',
    'Rainbow Flow',
    'Neon Corners',
    'Prism Edge',
    'Aurora Rim',
    'Laser Frame',
    'Gradient Spin',
    'Glow Pulse',
    'Chroma Wave',
    'Holo Sheen',
    'Electric Rim',
    'Sunset Edge',
    'Ocean Rim',
    'Lime Violet',
    'Party Lights',
  ],
  KadakAnimCategory.headline: [
    'Classic Marquee',
    'Typewriter',
    'Slide Cards',
    'Wave Glow',
    'Bold Rotation',
    'Neon Chips',
    'Ticker Tape',
    'Flip Words',
    'Glow Scroll',
    'Bounce Letters',
    'Elastic Banner',
    'Glass Ticker',
    'RGB Headline',
    'Shimmer Text',
    'Wave Letters',
  ],
  KadakAnimCategory.search: [
    'Glow Expand',
    'Pill Morph',
    'Slide Down',
    'Elastic Bar',
    'Neon Focus',
    'Glass Search',
    'Wave Hint',
    'Bounce Icon',
    'Shimmer Field',
    'Orbit Mic',
    'Pulse Cursor',
    'Flip Filters',
    'Cascade Results',
    'Spring Chips',
    'Aurora Border',
  ],
  KadakAnimCategory.loading: [
    'Neon Ring',
    'Frosted',
    'Cookie',
    'Liquid Ring',
    'Glass Orb',
    'Morphing Blob',
    'Glass Orbit',
    'Bounce Dots',
    'Wave Bars',
    'Pulse Heart',
    'Spin Cube',
    'Shimmer Skeleton',
    'Comet Ring',
    'Jelly Loader',
    'RGB Spinner',
  ],
  KadakAnimCategory.popup: [
    '3D Flip In',
    'Elastic Pop',
    'Glass Reveal',
    'Slide Up',
    'Cinema Zoom',
    'Bounce Sheet',
    'Neon Frame',
    'Wave Entry',
    'Morph Dialog',
    'Spring Scale',
    'Flip Card',
    'Glow Burst',
    'Parallax Pop',
    'Shimmer Edge',
    'Orbit Sparkle',
  ],
  KadakAnimCategory.background: [
    'Aurora Mesh',
    'Cyber Grid',
    'Glow Orbs',
    'Clean Matte',
    'Star Field',
    'Snow Drift',
    'Sakura Fall',
    'Gradient Flow',
    'Neon Waves',
    'Particle Dust',
    'Glass Blobs',
    'Retro Sun',
    'Prism Light',
    'Wave Lines',
    'Ambient Pulse',
  ],
};

int kadakAnimIndex(Map<String, int> selections, KadakAnimCategory c) =>
    (selections[c.name] ?? 0).clamp(0, 14);

/// Chune hue style ka asal animated preview / wrapper.
class KadakCategoryAnimation extends StatefulWidget {
  final KadakAnimCategory category;
  final int index;
  final Widget child;
  const KadakCategoryAnimation({
    super.key,
    required this.category,
    required this.index,
    required this.child,
  });

  @override
  State<KadakCategoryAnimation> createState() => _KadakCategoryAnimationState();
}

class _KadakCategoryAnimationState extends State<KadakCategoryAnimation>
    with SingleTickerProviderStateMixin {
  AnimationController? _ctrlInstance;
  AnimationController get _ctrl => _ctrlInstance ??= AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ctrl.stop();
      _ctrl.value = 0.5;
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ctrlInstance?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_ctrl.value);
        final i = widget.index % 15;
        var opacity = 1.0;
        var scale = 1.0;
        var dx = 0.0, dy = 0.0, rot = 0.0, rotY = 0.0;
        switch (i) {
          case 0:
            opacity = 0.35 + 0.65 * t;
          case 1:
            dx = (t - 0.5) * 24;
          case 2:
            scale = 0.88 + 0.24 * t;
          case 3:
            rot = (t - 0.5) * 0.35;
          case 4:
            rotY = (t - 0.5) * 1.6;
          case 5:
            dy = -math.sin(t * math.pi) * 14;
          case 6:
            scale = 0.9 + Curves.elasticOut.transform(t) * 0.18;
          case 7:
            scale = 0.97 + 0.06 * t;
          case 8:
            dx = math.sin(t * math.pi * 2) * 8;
            opacity = 0.6 + 0.4 * t;
          case 9:
            dy = math.sin(t * math.pi * 2) * 6;
          case 10:
            scale = 1 + math.sin(t * math.pi) * 0.1;
          case 11:
            dx = math.sin(t * math.pi * 6) * 4;
          case 12:
            rot = math.sin(t * math.pi * 2) * 0.12;
          case 13:
            rot = (t - 0.5) * 0.8;
            scale = 0.85 + 0.3 * t;
          default:
            scale = 0.92 + 0.16 * t;
            rotY = (t - 0.5) * 0.5;
        }
        return Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..translateByDouble(dx, dy, 0, 1)
              ..scaleByDouble(scale, scale, 1, 1)
              ..rotateZ(rot)
              ..rotateY(rotY),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}
