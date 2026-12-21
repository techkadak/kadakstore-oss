// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// User-selectable performance mode (Settings → Appearance & Motion).
///
/// Controls the expensive visual effects the audit flagged: backdrop
/// blur, the ambient animated background, and image fade-ins. Persisted
/// in AppPreferencesState (`performanceMode`) and published to the tree
/// by [KadakPerformanceScope] from app.dart; widgets read the resolved
/// [KadakPerformanceProfile] via `KadakPerformance.of(context)`.
enum KadakPerformanceMode {
  /// Pick a profile from the device/window: roomy windows get
  /// [KadakPerformanceMode.high], small/dense ones get
  /// [KadakPerformanceMode.balanced].
  auto('Auto', 'Adapts effects to your device and screen size'),

  /// Every effect on: genuine blur on opt-in surfaces, animated ambient.
  high('High', 'Full glass blur and animated background'),

  /// Blur only where a surface explicitly opts in (capped sigma),
  /// ambient background rendered static.
  balanced('Balanced', 'Less blur, static background — smoother scrolling'),

  /// No backdrop blur anywhere, no ambient layer, no image fade-ins.
  maximumPerformance(
    'Maximum Performance',
    'No blur or ambient animation — fastest on any phone',
  );

  final String label;
  final String description;
  const KadakPerformanceMode(this.label, this.description);

  static KadakPerformanceMode fromName(String? name) {
    for (final mode in KadakPerformanceMode.values) {
      if (mode.name == name) {
        return mode;
      }
    }
    return KadakPerformanceMode.auto;
  }
}

/// Resolved effect budget for the current mode + window. Widgets check
/// these flags instead of the raw mode so `auto` logic lives in one place.
@immutable
class KadakPerformanceProfile {
  /// The mode the user selected (may be `auto`).
  final KadakPerformanceMode mode;

  /// The concrete mode [mode] resolved to (never `auto`).
  final KadakPerformanceMode resolvedMode;

  /// Whether opt-in surfaces may use a real BackdropFilter blur.
  final bool allowBackdropBlur;

  /// Upper bound for any blur sigma.
  final double maxBlurSigma;

  /// Whether the ambient background layer is rendered at all.
  final bool showAmbientLayer;

  /// Whether the ambient layer animates (vs. a static render).
  final bool animateAmbient;

  /// Fade-in duration for network images (zero = instant/gapless).
  final Duration imageFadeInDuration;

  /// Phase 8: decoded-image memory cache ki seema (bytes + ginti).
  /// Kamzor phone par Maximum Performance mein ye chhoti rehti hai
  /// taaki scroll ke dauraan memory dabav se jank na aaye.
  final int maxImageCacheBytes;
  final int maxImageCacheCount;

  /// Sajawati (decorative) repeating animation chalegi ya nahi.
  /// Maximum Performance mein band — kaam ke feedback (tap/slide)
  /// phir bhi bane rehte hain.
  final bool allowDecorativeAnimation;

  const KadakPerformanceProfile({
    required this.mode,
    required this.resolvedMode,
    required this.allowBackdropBlur,
    required this.maxBlurSigma,
    required this.showAmbientLayer,
    required this.animateAmbient,
    required this.imageFadeInDuration,
    this.maxImageCacheBytes = 64 << 20,
    this.maxImageCacheCount = 250,
    this.allowDecorativeAnimation = true,
  });

  /// Default profile when no scope is present (e.g. isolated previews):
  /// balanced — no surprise blur cost.
  static const KadakPerformanceProfile fallback = KadakPerformanceProfile(
    mode: KadakPerformanceMode.auto,
    resolvedMode: KadakPerformanceMode.balanced,
    allowBackdropBlur: true,
    maxBlurSigma: 12,
    showAmbientLayer: true,
    animateAmbient: false,
    imageFadeInDuration: Duration(milliseconds: 120),
  );

  /// Resolves [mode] against the current window/media.
  factory KadakPerformanceProfile.resolve(
    KadakPerformanceMode mode,
    MediaQueryData media,
  ) {
    var resolved = mode;
    if (mode == KadakPerformanceMode.auto) {
      final size = media.size;
      final roomy =
          size.width >= 600 ||
          (size.width >= 400 && media.devicePixelRatio < 2.75);
      resolved = roomy
          ? KadakPerformanceMode.high
          : KadakPerformanceMode.balanced;
      if (media.disableAnimations) {
        resolved = KadakPerformanceMode.balanced;
      }
    }
    return switch (resolved) {
      KadakPerformanceMode.high => KadakPerformanceProfile(
        mode: mode,
        resolvedMode: resolved,
        allowBackdropBlur: true,
        maxBlurSigma: 24,
        showAmbientLayer: true,
        animateAmbient: !media.disableAnimations,
        imageFadeInDuration: const Duration(milliseconds: 160),
        maxImageCacheBytes: 96 << 20,
        maxImageCacheCount: 400,
        allowDecorativeAnimation: true,
      ),
      KadakPerformanceMode.balanced => KadakPerformanceProfile(
        mode: mode,
        resolvedMode: resolved,
        allowBackdropBlur: true,
        maxBlurSigma: 12,
        showAmbientLayer: true,
        animateAmbient: false,
        imageFadeInDuration: const Duration(milliseconds: 120),
        maxImageCacheBytes: 64 << 20,
        maxImageCacheCount: 250,
        allowDecorativeAnimation: true,
      ),
      KadakPerformanceMode.maximumPerformance => KadakPerformanceProfile(
        mode: mode,
        resolvedMode: resolved,
        allowBackdropBlur: false,
        maxBlurSigma: 0,
        showAmbientLayer: false,
        animateAmbient: false,
        imageFadeInDuration: Duration.zero,
        maxImageCacheBytes: 32 << 20,
        maxImageCacheCount: 120,
        allowDecorativeAnimation: false,
      ),
      KadakPerformanceMode.auto => KadakPerformanceProfile.fallback,
    };
  }

  /// Effective blur sigma for a surface that opted into blur with
  /// [requestedSigma]; 0 means "render without BackdropFilter".
  double blurSigmaFor(double requestedSigma) {
    if (!allowBackdropBlur || requestedSigma <= 0.5) {
      return 0;
    }
    return requestedSigma.clamp(0, maxBlurSigma);
  }

  @override
  bool operator ==(Object other) {
    return other is KadakPerformanceProfile &&
        other.mode == mode &&
        other.resolvedMode == resolvedMode &&
        other.allowBackdropBlur == allowBackdropBlur &&
        other.maxBlurSigma == maxBlurSigma &&
        other.showAmbientLayer == showAmbientLayer &&
        other.animateAmbient == animateAmbient &&
        other.imageFadeInDuration == imageFadeInDuration &&
        other.maxImageCacheBytes == maxImageCacheBytes &&
        other.maxImageCacheCount == maxImageCacheCount &&
        other.allowDecorativeAnimation == allowDecorativeAnimation;
  }

  @override
  int get hashCode => Object.hash(
    mode,
    resolvedMode,
    allowBackdropBlur,
    maxBlurSigma,
    showAmbientLayer,
    animateAmbient,
    imageFadeInDuration,
    maxImageCacheBytes,
    maxImageCacheCount,
    allowDecorativeAnimation,
  );
}

/// Publishes the user's [KadakPerformanceMode] to the widget tree.
/// Installed once in app.dart above the Navigator so routes and dialogs
/// all see it.
class KadakPerformanceScope extends StatelessWidget {
  final KadakPerformanceMode mode;
  final Widget child;

  const KadakPerformanceScope({
    super.key,
    required this.mode,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final profile = KadakPerformanceProfile.resolve(
      mode,
      MediaQuery.of(context),
    );
    // Phase 8: image cache seema asal mein laagu (mode badalte hi).
    final imageCache = PaintingBinding.instance.imageCache;
    if (imageCache.maximumSizeBytes != profile.maxImageCacheBytes) {
      imageCache.maximumSizeBytes = profile.maxImageCacheBytes;
    }
    if (imageCache.maximumSize != profile.maxImageCacheCount) {
      imageCache.maximumSize = profile.maxImageCacheCount;
    }
    return _KadakPerformanceInherited(profile: profile, child: child);
  }
}

class _KadakPerformanceInherited extends InheritedWidget {
  final KadakPerformanceProfile profile;

  const _KadakPerformanceInherited({
    required this.profile,
    required super.child,
  });

  @override
  bool updateShouldNotify(_KadakPerformanceInherited oldWidget) {
    return oldWidget.profile != profile;
  }
}

/// Helper for reading the current performance profile.
abstract final class KadakPerformance {
  /// Resolved profile for [context]; balanced fallback if no scope.
  static KadakPerformanceProfile of(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<_KadakPerformanceInherited>()
            ?.profile ??
        KadakPerformanceProfile.fallback;
  }
}
