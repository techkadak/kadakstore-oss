// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/widgets/glass_surface.dart';
import 'package:kadakstore_oss/core/widgets/kadak_bottom_nav.dart';
import 'package:kadakstore_oss/features/discover/discover_screen.dart';
import 'package:kadakstore_oss/features/member_card/member_card.dart';

Widget _landscapeHome(ThemePresetId preset) {
  final config = ThemeStudioConfig(preset: preset);
  return ProviderScope(
    child: MaterialApp(
      theme: buildKadakTheme(config, platformBrightness: Brightness.dark),
      home: KadakGradientScaffold(
        body: Row(children: [
          KadakNavigationRail(
            currentIndex: 0,
            onSelect: (_) {},
            destinations: const [
              KadakNavDestination(
                  icon: Icons.home_outlined, activeIcon: Icons.home, label: 'Home'),
              KadakNavDestination(
                  icon: Icons.search_outlined, activeIcon: Icons.search, label: 'Search'),
              KadakNavDestination(
                  icon: Icons.download_outlined,
                  activeIcon: Icons.download,
                  label: 'Downloads'),
            ],
          ),
          const Expanded(child: DiscoverScreen()),
        ]),
      ),
    ),
  );
}

void main() {
  // Regression: landscape mein sirf side rail dikhta tha, content nahi
  // (iPhone/iOS-glass style theme par report hua tha). Har preset par
  // landscape home content render hona chahiye, rail ke saath-saath.
  for (final preset in [
    ThemePresetId.iosGlass,
    ThemePresetId.techKadak,
    ThemePresetId.liquidGlass,
    ThemePresetId.kadakCinema,
    ThemePresetId.nothingOs,
  ]) {
    testWidgets('landscape home content dikhta hai: ${preset.label}', (tester) async {
      tester.view.physicalSize = const Size(2400, 1080);
      tester.view.devicePixelRatio = 3.0; // 800x360 logical landscape
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_landscapeHome(preset));
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.takeException(), isNull);
      // Rail bhi hai aur content bhi (search bar / greeting area).
      expect(find.bySemanticsLabel('Home'), findsWidgets);
      final contentTexts = find
          .byType(Text)
          .evaluate()
          .map((e) => (e.widget as Text).data ?? '')
          .toList();
      expect(
        contentTexts.any((t) =>
            t.contains('Search') || t.contains('KadakStore') || t.contains('Hey')),
        isTrue,
        reason: 'landscape content missing for ${preset.label}: $contentTexts',
      );
      // Content rail ke right side mein hai, poori width nahi kha raha.
      final searchFinder = find.textContaining('Search "');
      if (searchFinder.evaluate().isNotEmpty) {
        expect(tester.getTopLeft(searchFinder.first).dx, greaterThan(60));
      }
    });
  }

  testWidgets('lamba naam member card par pura dikhta hai, cut nahi hota',
      (tester) async {
    const longName = 'Rohit Kumar Sharma Tech Kadak Wala';
    final data = KadakMemberCardData(
      name: longName,
      memberId: 'TK-ABCD-1234',
      cardNumber: '5310 1234 ABCD 1234',
      isGuest: false,
      issuedAt: DateTime(2026, 12, 19),
    );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: KadakMemberCard3D(data: data)),
    ));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text(longName.toUpperCase()), findsOneWidget);
  });
}
