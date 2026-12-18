// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'kadak_breakpoints.dart';
import 'kadak_window_info.dart';

/// LayoutBuilder-based responsive builder.
///
/// Computes a [KadakWindowInfo] from the actual constraints this widget
/// receives (not the physical screen), so layouts stay correct in
/// split-screen, inside the shell's rail layout, and in dialogs. The
/// info is also published via [KadakWindowScope] so descendants can read
/// `context.kadakWindow` without another LayoutBuilder.
///
/// ```dart
/// KadakResponsiveBuilder(
///   builder: (context, window) => window.isLandscape
///       ? const WideLayout()
///       : const TallLayout(),
/// )
/// ```
class KadakResponsiveBuilder extends StatelessWidget {
  final Widget Function(BuildContext context, KadakWindowInfo window) builder;

  const KadakResponsiveBuilder({super.key, required this.builder});

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final info = KadakWindowInfo.fromConstraints(constraints, media: media);
        return KadakWindowScope(
          info: info,
          child: Builder(builder: (context) => builder(context, info)),
        );
      },
    );
  }
}

/// Picks a value by window class — handy for paddings, column counts and
/// other scalars without a full builder:
///
/// ```dart
/// final columns = KadakResponsiveValue.of(context,
///     compact: 2, medium: 3, expanded: 4, large: 5);
/// ```
abstract final class KadakResponsiveValue {
  static T of<T>(
    BuildContext context, {
    required T compact,
    T? medium,
    T? expanded,
    T? large,
  }) {
    return forWindow(
      KadakWindowInfo.of(context),
      compact: compact,
      medium: medium,
      expanded: expanded,
      large: large,
    );
  }

  static T forWindow<T>(
    KadakWindowInfo window, {
    required T compact,
    T? medium,
    T? expanded,
    T? large,
  }) {
    return switch (window.windowClass) {
      KadakWindowClass.compact => compact,
      KadakWindowClass.medium => medium ?? compact,
      KadakWindowClass.expanded => expanded ?? medium ?? compact,
      KadakWindowClass.large => large ?? expanded ?? medium ?? compact,
    };
  }
}
