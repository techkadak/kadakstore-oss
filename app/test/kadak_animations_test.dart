// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/animations/kadak_animations.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';

Widget _wrapWithTheme(Widget child, {bool disableAnimations = false}) {
  const cfg = ThemeStudioConfig();
  final theme = buildKadakTheme(cfg, platformBrightness: Brightness.dark);
  return MediaQuery(
    data: MediaQueryData(disableAnimations: disableAnimations),
    child: MaterialApp(
      theme: theme,
      home: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  testWidgets('KadakWalletStack fans out and tucks in on tap', (tester) async {
    bool tapped = false;
    await tester.pumpWidget(
      _wrapWithTheme(
        KadakWalletStack(
          pocketTitle: 'Test Vault',
          pocketValue: '100 XP',
          pocketSubtitle: 'Tap to fan',
          cards: [
            KadakWalletCardItem(
              title: 'Treasure',
              subtitle: 'Open chest',
              badge: '2 Ready',
              icon: Icons.card_giftcard_rounded,
              gradient: const [Colors.orange, Colors.red],
              onTap: () => tapped = true,
            ),
          ],
        ),
      ),
    );

    expect(find.text('Fan Out'), findsOneWidget);
    await tester.tap(find.text('Fan Out'));
    await tester.pumpAndSettle();
    expect(find.text('Tuck In'), findsOneWidget);

    await tester.tap(find.text('Treasure'));
    await tester.pump();
    expect(tapped, isTrue);
  });

  testWidgets('KadakSmartGridToggle switches between list and grid', (tester) async {
    bool isGrid = false;
    await tester.pumpWidget(
      _wrapWithTheme(
        StatefulBuilder(
          builder: (context, setState) => KadakSmartGridToggle(
            isGrid: isGrid,
            onChanged: (v) => setState(() => isGrid = v),
          ),
        ),
      ),
    );

    expect(isGrid, isFalse);
    await tester.tap(find.byIcon(Icons.grid_view_rounded));
    await tester.pumpAndSettle();
    expect(isGrid, isTrue);
  });

  testWidgets('KadakNeonBorderCard and KadakBadgeShowcaseCard respect reduced motion',
      (tester) async {
    await tester.pumpWidget(
      _wrapWithTheme(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            KadakNeonBorderCard(
              active: true,
              child: Padding(
                padding: EdgeInsets.all(8),
                child: Text('NeonCard'),
              ),
            ),
            KadakBadgeShowcaseCard(
              unlocked: false,
              child: Text('LockedBadge'),
            ),
            KadakBadgeShowcaseCard(
              unlocked: true,
              isLegendary: true,
              child: Text('LegendaryBadge'),
            ),
          ],
        ),
        disableAnimations: true,
      ),
    );

    expect(find.text('NeonCard'), findsOneWidget);
    expect(find.text('LockedBadge'), findsOneWidget);
    expect(find.text('LegendaryBadge'), findsOneWidget);
  });

  testWidgets('KadakCarousel3D renders and swipes smoothly', (tester) async {
    await tester.pumpWidget(
      _wrapWithTheme(
        SizedBox(
          width: 360,
          child: KadakCarousel3D(
            itemCount: 3,
            itemBuilder: (_, idx, focused) => Container(
              color: Colors.blue,
              child: Center(child: Text('Slide $idx')),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Slide 0'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(-260, 0));
    await tester.pumpAndSettle();
    expect(find.text('Slide 1'), findsOneWidget);
  });
}
