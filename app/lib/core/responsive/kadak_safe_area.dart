// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'kadak_responsive_builder.dart';

/// Consistent safe-area wrapper for shell branch screens.
///
/// Policy (Phase A): branch screens protect the top (status bar / cutout)
/// and the sides (landscape cutouts, rail-adjacent edge), but NOT the
/// bottom — the shell's navigation chrome owns the bottom inset, and
/// scrollable content clears it via `KadakInsets.bottomContentPadding`.
/// Screens that render their own bottom bar should pass `bottom: true`.
class KadakSafeArea extends StatelessWidget {
  final Widget child;
  final bool top;
  final bool bottom;
  final bool left;
  final bool right;
  final EdgeInsets minimum;

  const KadakSafeArea({
    super.key,
    required this.child,
    this.top = true,
    this.bottom = false,
    this.left = true,
    this.right = true,
    this.minimum = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      minimum: minimum,
      child: child,
    );
  }
}

/// Centers page content and caps its width on expanded/large windows so
/// lists and text don't stretch edge-to-edge on tablets, while staying
/// full-bleed on phones. Optionally applies the horizontal page-padding
/// token and [KadakSafeArea].
///
/// ```dart
/// KadakContentContainer(
///   child: ListView(...),
/// )
/// ```
class KadakContentContainer extends StatelessWidget {
  final Widget child;

  /// Apply the window-class horizontal page padding.
  final bool applyPagePadding;

  /// Wrap in [KadakSafeArea] (top/sides, bottom owned by shell nav).
  final bool applySafeArea;

  /// Override the content max width (defaults to the window token).
  final double? maxWidth;

  const KadakContentContainer({
    super.key,
    required this.child,
    this.applyPagePadding = false,
    this.applySafeArea = true,
    this.maxWidth,
  });

  @override
  Widget build(BuildContext context) {
    return KadakResponsiveBuilder(
      builder: (context, window) {
        Widget content = child;
        if (applyPagePadding) {
          content = Padding(
            padding: EdgeInsets.symmetric(horizontal: window.pagePadding),
            child: content,
          );
        }
        content = Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: maxWidth ?? window.contentMaxWidth,
            ),
            child: content,
          ),
        );
        if (applySafeArea) {
          content = KadakSafeArea(child: content);
        }
        return content;
      },
    );
  }
}
