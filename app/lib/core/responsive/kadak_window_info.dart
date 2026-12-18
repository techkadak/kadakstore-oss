// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'kadak_breakpoints.dart';
import 'kadak_responsive_tokens.dart';

/// Immutable snapshot of the window a widget is laid out in.
///
/// Prefer obtaining this from `KadakResponsiveBuilder` (LayoutBuilder
/// constraints — correct inside split-screen, dialogs and the shell's
/// rail layout) over [KadakWindowInfo.of] (full-screen MediaQuery), but
/// the MediaQuery variant is fine for top-level screens.
@immutable
class KadakWindowInfo {
  /// Available size in logical pixels (constraints, not necessarily the
  /// physical screen).
  final Size size;

  /// System safe-area insets (status bar, gesture bar, cutouts).
  final EdgeInsets viewPadding;

  /// Device pixel ratio of the current view.
  final double devicePixelRatio;

  /// Effective text scaler (system scale composed with the user's
  /// in-app UI font scale — see app.dart).
  final TextScaler textScaler;

  const KadakWindowInfo({
    required this.size,
    this.viewPadding = EdgeInsets.zero,
    this.devicePixelRatio = 1,
    this.textScaler = TextScaler.noScaling,
  });

  /// Builds info from LayoutBuilder [constraints], borrowing safe-area /
  /// DPR / text-scaler from [media] when provided.
  factory KadakWindowInfo.fromConstraints(
    BoxConstraints constraints, {
    MediaQueryData? media,
  }) {
    final width = constraints.hasBoundedWidth
        ? constraints.maxWidth
        : (media?.size.width ?? 0);
    final height = constraints.hasBoundedHeight
        ? constraints.maxHeight
        : (media?.size.height ?? 0);
    return KadakWindowInfo(
      size: Size(width, height),
      viewPadding: media?.viewPadding ?? EdgeInsets.zero,
      devicePixelRatio: media?.devicePixelRatio ?? 1,
      textScaler: media?.textScaler ?? TextScaler.noScaling,
    );
  }

  /// Builds info from the ambient [MediaQuery] (full window).
  factory KadakWindowInfo.fromMediaQuery(MediaQueryData media) {
    return KadakWindowInfo(
      size: media.size,
      viewPadding: media.viewPadding,
      devicePixelRatio: media.devicePixelRatio,
      textScaler: media.textScaler,
    );
  }

  /// Window info for [context]: the nearest `KadakResponsiveBuilder`
  /// scope if present, otherwise the full-window MediaQuery.
  static KadakWindowInfo of(BuildContext context) {
    final scoped = KadakWindowScope.maybeOf(context);
    if (scoped != null) {
      return scoped;
    }
    return KadakWindowInfo.fromMediaQuery(MediaQuery.of(context));
  }

  double get width => size.width;
  double get height => size.height;

  /// Window-size class derived from [width].
  KadakWindowClass get windowClass =>
      KadakBreakpoints.windowClassForWidth(width);

  bool get isCompact => windowClass == KadakWindowClass.compact;
  bool get isMedium => windowClass == KadakWindowClass.medium;
  bool get isExpanded => windowClass == KadakWindowClass.expanded;
  bool get isLarge => windowClass == KadakWindowClass.large;

  /// True when the window is wider than it is tall.
  bool get isLandscape => KadakBreakpoints.isLandscapeSize(width, height);

  /// True when the window is taller than (or as tall as) it is wide.
  bool get isPortrait => !isLandscape;

  /// True for short windows (landscape phones): compress vertical layout.
  bool get isShortHeight => KadakBreakpoints.isShortHeight(height);

  /// True for very short windows: collapse fixed-height heroes.
  bool get isVeryShortHeight => KadakBreakpoints.isVeryShortHeight(height);

  /// Navigation chrome the shell uses at this size.
  KadakNavType get navType => KadakBreakpoints.navTypeForSize(width, height);

  /// True when the shell shows the side navigation rail.
  bool get usesNavigationRail => navType == KadakNavType.navigationRail;

  /// Maximum width page content should stretch to at this size.
  double get contentMaxWidth =>
      KadakBreakpoints.contentMaxWidthFor(windowClass);

  /// Horizontal page padding token for this window class.
  double get pagePadding => KadakResponsiveTokens.pagePaddingFor(windowClass);

  /// Section gap token for this window class.
  double get sectionGap => KadakResponsiveTokens.sectionGapFor(windowClass);

  /// Card gap token for this window class.
  double get cardGap => KadakResponsiveTokens.cardGapFor(windowClass);

  /// How many grid columns of at least [minItemWidth] fit in [width]
  /// with [spacing] between them, clamped to [minColumns]..[maxColumns].
  int gridColumns({
    double minItemWidth = 160,
    double spacing = 12,
    int minColumns = 1,
    int maxColumns = 6,
  }) {
    return kadakAdaptiveGridColumns(
      width,
      minItemWidth: minItemWidth,
      spacing: spacing,
      minColumns: minColumns,
      maxColumns: maxColumns,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is KadakWindowInfo &&
        other.size == size &&
        other.viewPadding == viewPadding &&
        other.devicePixelRatio == devicePixelRatio &&
        other.textScaler == textScaler;
  }

  @override
  int get hashCode =>
      Object.hash(size, viewPadding, devicePixelRatio, textScaler);
}

/// Pure helper: column count for a grid of [availableWidth] where each
/// item wants at least [minItemWidth] and items are [spacing] apart.
int kadakAdaptiveGridColumns(
  double availableWidth, {
  double minItemWidth = 160,
  double spacing = 12,
  int minColumns = 1,
  int maxColumns = 6,
}) {
  if (availableWidth <= 0 || minItemWidth <= 0) {
    return minColumns;
  }
  final fit = ((availableWidth + spacing) / (minItemWidth + spacing)).floor();
  return fit.clamp(minColumns, maxColumns);
}

/// Inherited scope publishing the [KadakWindowInfo] computed by the
/// nearest `KadakResponsiveBuilder` to its descendants.
class KadakWindowScope extends InheritedWidget {
  final KadakWindowInfo info;

  const KadakWindowScope({super.key, required this.info, required super.child});

  static KadakWindowInfo? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<KadakWindowScope>()?.info;
  }

  @override
  bool updateShouldNotify(KadakWindowScope oldWidget) {
    return oldWidget.info != info;
  }
}

/// Convenience: `context.kadakWindow` for the current [KadakWindowInfo].
extension KadakWindowContext on BuildContext {
  KadakWindowInfo get kadakWindow => KadakWindowInfo.of(this);
}
