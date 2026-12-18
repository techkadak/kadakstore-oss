import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Local responsive-grid helpers for Phase C screens.
///
/// Deliberately independent of `core/responsive/` (owned by another agent):
/// grids size themselves from their own [LayoutBuilder] constraints via
/// [SliverGridDelegateWithMaxCrossAxisExtent], so a 320dp phone, landscape
/// phone and tablet all get sensible column counts from the same code.

/// Column count a max-extent grid delegate will choose for [width].
///
/// Mirrors [SliverGridDelegateWithMaxCrossAxisExtent] math:
/// `ceil((width + spacing) / (maxCrossAxisExtent + spacing))`, min 1.
int kadakGridColumns(
  double width, {
  required double maxCrossAxisExtent,
  double crossAxisSpacing = 0,
}) {
  if (!width.isFinite || width <= 0) return 1;
  final usable = width + crossAxisSpacing;
  final extent = maxCrossAxisExtent + crossAxisSpacing;
  return math.max(1, (usable / extent).ceil());
}

/// Max-extent delegate whose aspect ratio relaxes as text grows, so large
/// text scaling widens/tallens tiles instead of clipping chip/label rows.
///
/// [childAspectRatio] is the ratio at text scale 1.0; at scale `s` the
/// effective ratio is divided by `clamp(s, 1, 1.6)` (taller tiles).
SliverGridDelegateWithMaxCrossAxisExtent kadakResponsiveGridDelegate({
  required double maxCrossAxisExtent,
  double mainAxisSpacing = 10,
  double crossAxisSpacing = 10,
  double childAspectRatio = 1,
  double textScale = 1,
}) {
  final scale = textScale.clamp(1.0, 1.6);
  return SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: maxCrossAxisExtent,
    mainAxisSpacing: mainAxisSpacing,
    crossAxisSpacing: crossAxisSpacing,
    childAspectRatio: childAspectRatio / scale,
  );
}

/// Height for a fixed-height chip/tab rail that grows with text scaling
/// instead of clipping labels. Growth is capped so rails stay compact.
double kadakScaledRailHeight(double base, TextScaler textScaler) {
  final scale = textScaler.scale(1).clamp(1.0, 1.8);
  return base * scale;
}

/// True when [width] is wide enough for a two-pane (side-by-side) layout.
bool kadakIsWideLayout(double width) => width >= 760;
