/// Window-size classes and navigation-type decisions for KadakStore.
///
/// Phase A (v2.5) responsive foundation. Everything here is pure Dart
/// (width/height in logical pixels) so it can be unit-tested and reused
/// from LayoutBuilder constraints, MediaQuery, or plain numbers.
///
/// Window classes (by available width):
///  * [KadakWindowClass.compact]  — width < 360 (small phones, split-screen)
///  * [KadakWindowClass.medium]   — 360 <= width < 600 (most phones)
///  * [KadakWindowClass.expanded] — 600 <= width < 840 (landscape phones,
///    small tablets, foldables open)
///  * [KadakWindowClass.large]    — width >= 840 (tablets, desktop)
enum KadakWindowClass {
  compact,
  medium,
  expanded,
  large;

  /// True for compact + medium (single-column phone layouts).
  bool get isPhone =>
      this == KadakWindowClass.compact || this == KadakWindowClass.medium;

  /// True for expanded + large (multi-column / rail layouts).
  bool get isWide =>
      this == KadakWindowClass.expanded || this == KadakWindowClass.large;
}

/// Which primary navigation chrome the shell should render.
enum KadakNavType {
  /// Floating pill bar pinned to the bottom (portrait phones).
  bottomPill,

  /// Vertical side rail (landscape phones, expanded/large windows).
  /// Frees vertical space — important for the Browser branch, where a
  /// bottom pill + browser toolbar would crush the web content.
  navigationRail,
}

/// Breakpoint constants + pure decision helpers.
abstract final class KadakBreakpoints {
  /// Width below which the window is [KadakWindowClass.compact].
  static const double compactMaxWidth = 360;

  /// Width below which the window is [KadakWindowClass.medium].
  static const double mediumMaxWidth = 600;

  /// Width below which the window is [KadakWindowClass.expanded].
  static const double expandedMaxWidth = 840;

  /// Height below which a window counts as short (landscape phones are
  /// typically 360–430dp tall). Short windows should compress headers,
  /// hero sections and vertical padding.
  static const double shortHeightThreshold = 500;

  /// Height below which a window is very short (small landscape phones).
  /// Fixed-height heroes should collapse to a compact strip here.
  static const double veryShortHeightThreshold = 380;

  /// Minimum width (in landscape) at which the shell switches from the
  /// bottom pill to a side navigation rail.
  static const double railMinLandscapeWidth = 600;

  /// Window class for an available [width] in logical pixels.
  static KadakWindowClass windowClassForWidth(double width) {
    if (width < compactMaxWidth) {
      return KadakWindowClass.compact;
    }
    if (width < mediumMaxWidth) {
      return KadakWindowClass.medium;
    }
    if (width < expandedMaxWidth) {
      return KadakWindowClass.expanded;
    }
    return KadakWindowClass.large;
  }

  /// True when [width] > [height].
  static bool isLandscapeSize(double width, double height) => width > height;

  /// True when [height] is short enough to need compressed vertical layout.
  static bool isShortHeight(double height) => height < shortHeightThreshold;

  /// True when [height] is very short (see [veryShortHeightThreshold]).
  static bool isVeryShortHeight(double height) =>
      height < veryShortHeightThreshold;

  /// Navigation chrome decision for a window of [width] x [height].
  ///
  /// Rail for expanded/large windows and for landscape windows wide
  /// enough to spare a rail (landscape phones — this is also the Browser
  /// branch policy: landscape gets the rail so the web content keeps its
  /// height, portrait phones keep the bottom pill).
  static KadakNavType navTypeForSize(double width, double height) {
    if (windowClassForWidth(width).isWide) {
      return KadakNavType.navigationRail;
    }
    if (isLandscapeSize(width, height) && width >= railMinLandscapeWidth) {
      return KadakNavType.navigationRail;
    }
    return KadakNavType.bottomPill;
  }

  /// Maximum width page content should stretch to for [windowClass].
  /// Phone classes are unconstrained (full-bleed); wider windows cap the
  /// content column so text/cards don't stretch across a tablet.
  static double contentMaxWidthFor(KadakWindowClass windowClass) {
    return switch (windowClass) {
      KadakWindowClass.compact => double.infinity,
      KadakWindowClass.medium => 640,
      KadakWindowClass.expanded => 900,
      KadakWindowClass.large => 1200,
    };
  }
}
