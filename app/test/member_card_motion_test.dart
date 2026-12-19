// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/widgets/kadak_motion.dart';
import 'package:kadakstore_oss/features/member_card/member_card.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('font choices bahut saare hain aur naam unique hain', () {
    expect(FontFamilyChoice.values.length, greaterThanOrEqualTo(24));
    final names = FontFamilyChoice.values.map((f) => f.name).toSet();
    expect(names.length, FontFamilyChoice.values.length);
  });

  test('member card banta hai, persist hota hai, ID nahi badalti', () async {
    SharedPreferences.setMockInitialValues({});
    final c1 = MemberCardController();
    final card = await c1.ensureCard(name: 'Rohit', isGuest: true);
    expect(card.name, 'Rohit');
    expect(card.memberId, startsWith('TK-'));
    expect(card.cardNumber.split(' ').length, 4);

    // Sign-in ke baad naam/type update, ID wahi.
    final updated = await c1.ensureCard(name: 'Rohit Kumar', isGuest: false);
    expect(updated.memberId, card.memberId);
    expect(updated.cardNumber, card.cardNumber);
    expect(updated.isGuest, isFalse);
    expect(updated.name, 'Rohit Kumar');

    // Restart: naya controller prefs se load kare.
    final c2 = MemberCardController();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(c2.state?.memberId, card.memberId);
    expect(c2.state?.name, 'Rohit Kumar');
  });

  test('guest bina naam ke Guest card', () async {
    SharedPreferences.setMockInitialValues({});
    final c = MemberCardController();
    final card = await c.ensureCard(name: '  ', isGuest: true);
    expect(card.name, 'Guest');
    expect(card.isGuest, isTrue);
  });

  testWidgets('member card front par naam, ID, branding dikhta hai', (tester) async {
    final data = KadakMemberCardData(
      name: 'Rohit',
      memberId: 'TK-ABCD-1234',
      cardNumber: '5310 1234 ABCD 1234',
      isGuest: false,
      issuedAt: DateTime(2026, 12, 19),
    );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: KadakMemberCard3D(data: data)),
    ));
    expect(find.text('TECH KADAK'), findsOneWidget);
    expect(find.text('ROHIT'), findsOneWidget);
    expect(find.text('TK-ABCD-1234'), findsOneWidget);
    expect(find.textContaining('Not a payment card'), findsOneWidget);
  });

  testWidgets('card deck auto-swipe karta hai', (tester) async {
    var index = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: KadakCardDeck(
          itemCount: 3,
          height: 200,
          autoAdvance: const Duration(seconds: 2),
          onIndexChanged: (i) => index = i,
          itemBuilder: (context, i) => Card(child: Center(child: Text('Card $i'))),
        ),
      ),
    ));
    expect(find.text('Card 0'), findsWidgets);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 400));
    expect(index, 1);
  });

  testWidgets('kinetic text aur spring press render hote hain', (tester) async {
    var tapped = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(children: [
          const KineticText('TECH KADAK'),
          SpringPress(
            onTap: () => tapped = true,
            child: const SizedBox(width: 100, height: 50, child: Text('Dabao')),
          ),
        ]),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 950));
    await tester.tap(find.text('Dabao'));
    expect(tapped, isTrue);
  });

  testWidgets('stacked cards tap par expand hote hain', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: KadakStackedCards(children: [
          Card(child: ListTile(title: Text('Pehla'))),
          Card(child: ListTile(title: Text('Doosra'))),
        ]),
      ),
    ));
    expect(find.text('+1 aur'), findsOneWidget);
    await tester.tap(find.text('Pehla'));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Stack karo'), findsOneWidget);
  });

  testWidgets('member card provider scope mein kaam karta hai', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ProviderScope(
      child: MaterialApp(home: MemberCardPreviewScreen()),
    ));
    await tester.pump();
    // Card abhi nahi bana toh loading dikhega, crash nahi.
    expect(find.byType(Scaffold), findsOneWidget);
  });
}
