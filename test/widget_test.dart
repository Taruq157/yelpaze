import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yelpaze/logic/models.dart';
import 'package:yelpaze/main.dart';
import 'package:yelpaze/state/app_state.dart';

void main() {
  testWidgets('menüden kuruluma, oradan oyuna geçilir', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final app = AppState(builtInDecks: const [
      Deck(id: 'genel', name: 'deck.genel', cards: [
        SpectrumCard(id: 'g1', left: 'Soğuk', right: 'Sıcak'),
        SpectrumCard(id: 'g2', left: 'Ucuz', right: 'Pahalı'),
      ]),
    ]);
    await tester.pumpWidget(YelpazeApp(state: app));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Yeni Oyun'), findsOneWidget);
    await tester.tap(find.text('Yeni Oyun'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Oyun Kurulumu'), findsOneWidget);
    await tester.ensureVisible(find.text('Başla!'));
    await tester.tap(find.text('Başla!'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(app.game, isNotNull);
    expect(find.text('Tur 1'), findsOneWidget);
    expect(find.textContaining('Hedefi göster'), findsOneWidget);

    // Hedefe bak → ipucu ver → ibreyi kilitle → rakip tahmini → perde açılır
    await tester.tap(find.textContaining('Hedefi göster'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('İpucunu verdim'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(app.phase, Phase.guess);
    await tester.tap(find.textContaining('İbreyi kilitle'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(app.phase, Phase.opponent);
    await tester.tap(find.text('Solunda'));
    // açılış → takım puanı → (varsa) rakip +1 sırayla oynar; "Puanları gör" sonra açılır
    await tester.pump(const Duration(milliseconds: 3500));
    expect(app.phase, Phase.reveal);
    expect(app.game!.round.result, isNotNull);

    await tester.tap(find.text('Puanları gör'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('TUR SONUCU'), findsOneWidget);

    // Bekleyen zamanlayıcıları bitir
    await tester.pump(const Duration(seconds: 3));
  });
}
