// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../theme/kadak_theme.dart';
import '../theme/premium_design.dart';
import 'kadak_breakpoints.dart';

/// Spacing / sizing tokens that adapt to the window class.
///
/// Screens should read these instead of hardcoding paddings, so the same
/// layout breathes on a tablet and stays tight on a 320dp phone.
abstract final class KadakResponsiveTokens {
  /// Horizontal page padding for [windowClass].
  static double pagePaddingFor(KadakWindowClass windowClass) {
    return switch (windowClass) {
      KadakWindowClass.compact => 12,
      KadakWindowClass.medium => 16,
      KadakWindowClass.expanded => 24,
      KadakWindowClass.large => 32,
    };
  }

  /// Gap between major page sections.
  static double sectionGapFor(KadakWindowClass windowClass) {
    return switch (windowClass) {
      KadakWindowClass.compact => 14,
      KadakWindowClass.medium => 16,
      KadakWindowClass.expanded => 24,
      KadakWindowClass.large => 28,
    };
  }

  /// Gap between cards in a list/grid.
  static double cardGapFor(KadakWindowClass windowClass) {
    return switch (windowClass) {
      KadakWindowClass.compact => 10,
      KadakWindowClass.medium => 12,
      KadakWindowClass.expanded => 16,
      KadakWindowClass.large => 18,
    };
  }

  /// Vertical padding at the top of a scrollable page (below the status
  /// bar / app bar). Compressed on short (landscape) windows.
  static double pageTopPadding({required bool isShortHeight}) {
    return isShortHeight ? 8 : 12;
  }
}

/// Metrics of the shell navigation chrome, shared by the nav widgets and
/// by [KadakInsets] so content clearance always matches the real nav size
/// instead of magic numbers (the old hardcoded 92/102/110/118/130 offsets).
abstract final class KadakNavMetrics {
  /// Width below which the bottom pill switches to its compact form
  /// (smaller chips, icon-only inactive tabs, smaller menu button).
  /// A 320dp phone with 7 tabs + menu button must fit without truncation.
  static const double compactNavMaxWidth = 400;

  /// Height of the bottom nav bar itself (excluding margins/safe area
  /// and the raised centre tab's overflow room). Phase 4: 5 tab with
  /// labels + raised Browser circle need the taller bar.
  static double bottomNavHeightFor(double width) {
    return width < compactNavMaxWidth ? 68 : 74;
  }

  /// Asli nav chrome ki unchai design ke hisaab se (CODEX QA
  /// v3.11.0): winter design label ke saath unche hain aur snow-cap /
  /// ubhre gole ke liye upar jagah reserve hoti hai. Pehle content
  /// padding purani 68/74 unchai par thi, isliye Ice Raised mein
  /// aakhri item gole ke neeche ~10px dab jaata tha. Nav widget aur
  /// [KadakInsets] dono yahi use karte hain taaki hisaab na bhatke.
  static ({double barHeight, double topReserve}) bottomNavChromeFor(
    double width, {
    required NavDesign design,
    required bool showLabels,
  }) {
    final compact = width < compactNavMaxWidth;
    // v3.17: label wale naye styles unche, Center FAB / Curved ke
    // ubhre hisse ke liye upar jagah reserve.
    final barHeight = showLabels
        ? (compact ? 72.0 : 78.0)
        : (compact ? 66.0 : 72.0);
    final topReserve = design.topReserve;
    return (barHeight: barHeight, topReserve: topReserve);
  }

  /// Margin between the bottom pill and the screen edge / safe area.
  static double bottomNavMarginFor(double width) {
    return width < compactNavMaxWidth ? 8 : 12;
  }

  /// Horizontal screen-edge padding around the bottom pill row.
  static double bottomNavSidePaddingFor(double width) {
    return width < compactNavMaxWidth ? 10 : 14;
  }

  /// Diameter of the circular expandable-menu ('+') button next to the pill.
  static double menuButtonSizeFor(double width) {
    return width < compactNavMaxWidth ? 52 : 62;
  }

  /// Gap between the pill and the menu button.
  static double menuButtonGapFor(double width) {
    return width < compactNavMaxWidth ? 8 : 10;
  }

  /// Width of the side navigation rail.
  static double railWidthFor(KadakWindowClass windowClass) {
    return windowClass == KadakWindowClass.large ? 88 : 76;
  }
}

/// Insets-based content clearance helpers.
///
/// Use these for scroll-view bottom padding and for floating elements
/// (download pill, dock menu) instead of hardcoded bottom offsets: they
/// account for the system safe area, the actual nav chrome in use
/// (bottom pill vs side rail) and the current window width.
abstract final class KadakInsets {
  /// Distance from the bottom of the screen to the top edge of the bottom
  /// navigation pill, including the system bottom safe-area inset.
  /// Returns just the safe-area inset when a side rail is in use.
  static double bottomNavTopOffset(BuildContext context) {
    final media = MediaQuery.of(context);
    final navType = KadakBreakpoints.navTypeForSize(
      media.size.width,
      media.size.height,
    );
    if (navType == KadakNavType.navigationRail) {
      return media.viewPadding.bottom;
    }
    // Design-aware chrome height (winter nav uncha + top reserve).
    // Theme extension na mile toh purana hisaab.
    final tokens = Theme.of(context).extension<KadakDesignTokens>();
    final chrome = tokens == null
        ? null
        : KadakNavMetrics.bottomNavChromeFor(
            media.size.width,
            design: tokens.navDesign,
            showLabels: tokens.navDesign.showLabels && tokens.showNavLabels,
          );
    return media.viewPadding.bottom +
        KadakNavMetrics.bottomNavMarginFor(media.size.width) +
        (chrome == null
            ? KadakNavMetrics.bottomNavHeightFor(media.size.width)
            : chrome.barHeight + chrome.topReserve);
  }

  /// Bottom padding scrollable content needs so its last item clears the
  /// navigation chrome, plus [extra] breathing room.
  ///
  /// Replaces the old hardcoded `110`/`130` bottom paddings: on a phone
  /// this is nav height + margin + safe area + [extra]; with a side rail
  /// (landscape/expanded) it collapses to safe area + [extra].
  static double bottomContentPadding(
    BuildContext context, {
    double extra = 16,
  }) {
    return bottomNavTopOffset(context) + extra;
  }

  /// Bottom offset for a floating element that should sit just above the
  /// navigation chrome (download pill, expandable dock menu, FAB-like
  /// banners), with [gap] between the element and the nav.
  static double floatingBottomOffset(BuildContext context, {double gap = 12}) {
    return bottomNavTopOffset(context) + gap;
  }
}
