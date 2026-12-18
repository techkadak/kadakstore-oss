// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'kadak_window_info.dart';

/// Builds a [SliverGridDelegate] whose column count adapts to
/// [availableWidth]: as many columns of at least [minItemWidth] as fit,
/// clamped to [minColumns]..[maxColumns]. Use inside a LayoutBuilder:
///
/// ```dart
/// LayoutBuilder(
///   builder: (context, constraints) => GridView.builder(
///     gridDelegate: kadakAdaptiveGridDelegate(
///       constraints.maxWidth,
///       minItemWidth: 160,
///       childAspectRatio: 0.72,
///     ),
///     ...
///   ),
/// )
/// ```
SliverGridDelegateWithFixedCrossAxisCount kadakAdaptiveGridDelegate(
  double availableWidth, {
  double minItemWidth = 160,
  double spacing = 12,
  int minColumns = 1,
  int maxColumns = 6,
  double childAspectRatio = 1,
  double? mainAxisExtent,
}) {
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: kadakAdaptiveGridColumns(
      availableWidth,
      minItemWidth: minItemWidth,
      spacing: spacing,
      minColumns: minColumns,
      maxColumns: maxColumns,
    ),
    mainAxisSpacing: spacing,
    crossAxisSpacing: spacing,
    childAspectRatio: childAspectRatio,
    mainAxisExtent: mainAxisExtent,
  );
}

/// A grid whose column count adapts to the available width instead of a
/// fixed `crossAxisCount` (the audit found every grid hardcoded, so
/// landscape/tablet widths were wasted and 320dp phones squeezed).
///
/// Drop-in replacement for `GridView.builder` with a fixed delegate:
/// pass [minItemWidth] (the narrowest an item may get) and the column
/// count follows from the constraints.
class KadakAdaptiveGrid extends StatelessWidget {
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  /// Narrowest an item may become before a column is dropped.
  final double minItemWidth;
  final int minColumns;
  final int maxColumns;
  final double spacing;
  final double childAspectRatio;
  final double? mainAxisExtent;
  final EdgeInsetsGeometry? padding;
  final bool shrinkWrap;
  final ScrollPhysics? physics;

  const KadakAdaptiveGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.minItemWidth = 160,
    this.minColumns = 1,
    this.maxColumns = 6,
    this.spacing = 12,
    this.childAspectRatio = 1,
    this.mainAxisExtent,
    this.padding,
    this.shrinkWrap = false,
    this.physics,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding =
            padding?.resolve(TextDirection.ltr).horizontal ?? 0;
        return GridView.builder(
          padding: padding,
          shrinkWrap: shrinkWrap,
          physics: physics,
          itemCount: itemCount,
          gridDelegate: kadakAdaptiveGridDelegate(
            constraints.maxWidth - horizontalPadding,
            minItemWidth: minItemWidth,
            spacing: spacing,
            minColumns: minColumns,
            maxColumns: maxColumns,
            childAspectRatio: childAspectRatio,
            mainAxisExtent: mainAxisExtent,
          ),
          itemBuilder: itemBuilder,
        );
      },
    );
  }
}

/// Sliver version of [KadakAdaptiveGrid] for CustomScrollView pages.
class KadakAdaptiveSliverGrid extends StatelessWidget {
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double minItemWidth;
  final int minColumns;
  final int maxColumns;
  final double spacing;
  final double childAspectRatio;
  final double? mainAxisExtent;

  const KadakAdaptiveSliverGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.minItemWidth = 160,
    this.minColumns = 1,
    this.maxColumns = 6,
    this.spacing = 12,
    this.childAspectRatio = 1,
    this.mainAxisExtent,
  });

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        return SliverGrid.builder(
          itemCount: itemCount,
          gridDelegate: kadakAdaptiveGridDelegate(
            constraints.crossAxisExtent,
            minItemWidth: minItemWidth,
            spacing: spacing,
            minColumns: minColumns,
            maxColumns: maxColumns,
            childAspectRatio: childAspectRatio,
            mainAxisExtent: mainAxisExtent,
          ),
          itemBuilder: itemBuilder,
        );
      },
    );
  }
}
