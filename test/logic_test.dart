import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yelpaze/i18n/strings.dart';
import 'package:yelpaze/logic/game.dart';
import 'package:yelpaze/logic/geometry.dart';
import 'package:yelpaze/logic/models.dart';
import 'package:yelpaze/logic/scoring.dart';

final cards = List.generate(6, (i) => SpectrumCard(id: 'c$i', left: 'Sol $i', right: 'Sağ $i'));

const config = GameConfig(
  teamNames: {TeamId.a: 'Kediler', TeamId.b: 'Köpekler'},
  players: {TeamId.a: ['Ada', 'Bora'], TeamId.b: []},
  targetScore: 10,
  catchUp: true,
);

GameConfig cfg({int targetScore = 10, bool catchUp = true, TeamId start = TeamId.a, Map<TeamId, String>? names}) =>
    GameConfig(
      teamNames: names ?? config.teamNames,
      players: config.players,
      targetScore: targetScore,
      catchUp: catchUp,
      startingTeam: start,
    );

Rng seq(List<double> v) {
  var i = 0;
  return () => v[i++ % v.length];
}

/// Hedefi sabitleyip turu oynatır.
GameState play(GameState s, double target, double needle, Direction guess) {
  final fixed = s.copyWith(round: s.round.copyWith(target: target));
  return resolveRound(setOpponentGuess(lockNeedle(fixed, needle), guess));
}

void main() {
  group('createGame', () {
    test('takımları ve ilk turu kurar', () {
      final g = createGame(config, cards, seq([0.5]));
      expect(g.teams[TeamId.a]!.name, 'Kediler');
      expect(g.teams[TeamId.b]!.name, 'Köpekler');
      expect(g.round.team, TeamId.a);
      expect(g.round.number, 1);
      expect(g.round.clueGiver, 'Ada');
      expect(g.usedCardIds, hasLength(1));
      expect(g.winner, isNull);
    });

    test('boş takım adına varsayılan ad verir', () {
      final g = createGame(cfg(names: {TeamId.a: '  ', TeamId.b: ''}), cards);
      expect(g.teams[TeamId.a]!.name, 'Takım A');
      expect(g.teams[TeamId.b]!.name, 'Takım B');
    });

    test('oyuncu yoksa İpucu Veren null olur', () {
      final g = createGame(cfg(start: TeamId.b), cards);
      expect(g.round.team, TeamId.b);
      expect(g.round.clueGiver, isNull);
    });
  });

  group('resolveRound', () {
    test('tahmin eden takıma 4, doğru tahmin eden rakibe 1 puan', () {
      final g = play(createGame(config, cards), 90, 92, Direction.left);
      expect(g.round.result!.points, 4);
      expect(g.round.result!.opponentPoints, 1);
      expect(g.teams[TeamId.a]!.score, 4);
      expect(g.teams[TeamId.b]!.score, 1);
      expect(g.history, hasLength(1));
    });

    test('yanlış rakip tahmini puan getirmez', () {
      final g = play(createGame(config, cards), 90, 120, Direction.right);
      expect(g.round.result!.points, 0);
      expect(g.teams[TeamId.b]!.score, 0);
    });

    test('ibre kilitlenmeden çalışmaz', () {
      expect(() => resolveRound(createGame(config, cards)), throwsStateError);
    });

    test('iki kez çağrılırsa puanı iki kez eklemez', () {
      final g = play(createGame(config, cards), 90, 90, Direction.left);
      expect(resolveRound(g).teams[TeamId.a]!.score, 4);
    });
  });

  group('tur geçişi', () {
    test('normalde sıra rakip takıma geçer', () {
      final g = advanceRound(play(createGame(config, cards), 90, 100, Direction.left), cards);
      expect(g.round.team, TeamId.b);
      expect(g.round.number, 2);
      expect(g.round.isBonus, isFalse);
      expect(g.round.needle, isNull);
      expect(g.round.result, isNull);
    });

    test('4 puan alan takım bir tur daha oynar', () {
      final g = advanceRound(play(createGame(config, cards), 90, 90, Direction.left), cards);
      expect(g.round.team, TeamId.a);
      expect(g.round.isBonus, isTrue);
      expect(g.round.clueGiver, 'Bora');
    });

    test('bonus kuralı kapalıysa 4 puanda da sıra değişir', () {
      final g = advanceRound(play(createGame(cfg(catchUp: false), cards), 90, 90, Direction.left), cards);
      expect(g.round.team, TeamId.b);
    });

    test('İpucu Veren takım içinde sırayla döner', () {
      var g = createGame(config, cards);
      final givers = [g.round.clueGiver];
      for (var i = 0; i < 4; i++) {
        g = advanceRound(play(g, 90, 150, Direction.left), cards);
        if (g.round.team == TeamId.a) givers.add(g.round.clueGiver);
      }
      expect(givers, ['Ada', 'Bora', 'Ada']);
    });

    test('sonuçlanmamış turdan sonraki tura geçilemez', () {
      expect(() => advanceRound(createGame(config, cards), cards), throwsStateError);
    });
  });

  group('kazanan', () {
    test('hedef puana ilk ulaşan kazanır', () {
      var g = createGame(cfg(targetScore: 8), cards);
      g = play(g, 90, 90, Direction.right);
      g = advanceRound(g, cards);
      g = play(g, 90, 90, Direction.right);
      expect(g.winner, TeamId.a);
      expect(identical(advanceRound(g, cards), g), isTrue);
    });

    test('eşit puanla aynı anda ulaşılırsa oyun sürer', () {
      Team t(TeamId id, int s) => Team(id: id, name: id.label, players: const [], score: s);
      expect(determineWinner({TeamId.a: t(TeamId.a, 10), TeamId.b: t(TeamId.b, 10)}, 10), isNull);
      expect(determineWinner({TeamId.a: t(TeamId.a, 10), TeamId.b: t(TeamId.b, 11)}, 10), TeamId.b);
      expect(determineWinner({TeamId.a: t(TeamId.a, 3), TeamId.b: t(TeamId.b, 9)}, 10), isNull);
    });
  });

  group('kartlar', () {
    test('aynı oyunda kart tekrar etmez', () {
      var g = createGame(config, cards);
      for (var i = 0; i < cards.length - 1; i++) {
        g = advanceRound(play(g, 90, 150, Direction.left), cards);
      }
      expect(g.usedCardIds.toSet().length, cards.length);
    });

    test('kartlar bitince baştan başlar', () {
      final r = drawCard(cards, cards.map((c) => c.id).toList(), () => 0);
      expect(r.card.id, 'c0');
      expect(r.usedIds, ['c0']);
    });

    test('boş destede hata verir', () {
      expect(() => drawCard(const [], const []), throwsStateError);
    });

    test('seçili destelerin kartlarını tekilleştirerek toplar', () {
      final decks = [
        Deck(id: 'd1', name: 'd1', cards: cards.sublist(0, 3)),
        Deck(id: 'd2', name: 'd2', cards: cards.sublist(2, 5)),
        Deck(id: 'd3', name: 'd3', cards: cards.sublist(5)),
      ];
      expect(collectCards(decks, ['d1', 'd2']).map((c) => c.id), ['c0', 'c1', 'c2', 'c3', 'c4']);
    });
  });

  group('puanlama', () {
    test('hedef her zaman kadranın içinde', () {
      expect(generateTarget(() => 0), closeTo(targetWidth / 2, 0.05));
      expect(generateTarget(() => 0.999999), closeTo(dialMax - targetWidth / 2, 0.05));
      expect(generateTarget(() => 0.5), 90);
      for (var i = 0; i < 500; i++) {
        final t = generateTarget();
        expect(t - targetWidth / 2, greaterThanOrEqualTo(0));
        expect(t + targetWidth / 2, lessThanOrEqualTo(dialMax));
      }
    });

    test('4/3/2/0 dilimleri', () {
      expect(scoreGuess(90, 90), 4);
      expect(scoreGuess(90, 90 + sliceWidth / 2), 4);
      expect(scoreGuess(90, 90 + sliceWidth), 3);
      expect(scoreGuess(90, 90 - sliceWidth * 1.5), 3);
      expect(scoreGuess(90, 90 + sliceWidth * 2), 2);
      expect(scoreGuess(90, 90 - sliceWidth * 2.5), 2);
      expect(scoreGuess(90, 90 + sliceWidth * 2.5 + 0.01), 0);
      expect(scoreGuess(90, 0), 0);
    });

    test('rakip tahmini', () {
      expect(targetSide(40, 100), Direction.left);
      expect(targetSide(140, 100), Direction.right);
      expect(targetSide(100, 100), isNull);
      expect(scoreOpponentGuess(40, 100, Direction.left), 1);
      expect(scoreOpponentGuess(40, 100, Direction.right), 0);
      expect(scoreOpponentGuess(100, 100, Direction.left), 0);
      expect(scoreOpponentGuess(40, 100, null), 0);
    });

    test('dilimler 2-3-4-3-2', () {
      final s = targetSlices(90);
      expect(s.map((x) => x.points), [2, 3, 4, 3, 2]);
      expect(s.first.start, closeTo(90 - targetWidth / 2, 1e-9));
      expect(s.last.end, closeTo(90 + targetWidth / 2, 1e-9));
      expect(clampAngle(-10), 0);
      expect(clampAngle(200), 180);
    });
  });

  group('geometri', () {
    test('açıyı ekran noktasına çevirir', () {
      const c = Offset(100, 100);
      expect(polarPoint(c, 50, 0).dx, closeTo(50, 1e-9));
      expect(polarPoint(c, 50, 90).dy, closeTo(50, 1e-9));
      expect(polarPoint(c, 50, 180).dx, closeTo(150, 1e-9));
    });

    test('dokunmayı açıya çevirir', () {
      const c = Offset(100, 100);
      expect(touchToAngle(const Offset(50, 99.999), c), closeTo(0, 0.01));
      expect(touchToAngle(const Offset(100, 20), c), closeTo(90, 1e-9));
      expect(touchToAngle(const Offset(20, 150), c), 0);
      expect(touchToAngle(const Offset(180, 150), c), 180);
      expect(touchToAngle(const Offset(150, 50), c), closeTo(135, 1e-9));
    });
  });

  group('veri', () {
    test('kart verisi: 5 deste, ≥150 kart, benzersiz id', () {
      final j = jsonDecode(File('assets/data/cards.json').readAsStringSync()) as Map<String, dynamic>;
      final decks = (j['decks'] as List).map((d) => Deck.fromJson(d as Map<String, dynamic>)).toList();
      final all = decks.expand((d) => d.cards).toList();
      expect(decks.map((d) => d.id), ['genel', 'yemek', 'pop', 'zor', 'parti']);
      expect(all.length, greaterThanOrEqualTo(150));
      expect(all.map((c) => c.id).toSet().length, all.length);
      for (final c in all) {
        expect(c.left.trim(), isNotEmpty);
        expect(c.right.trim(), isNotEmpty);
        expect(c.left, isNot(c.right));
      }
    });

    test('tüm metinlerin İngilizcesi var', () {
      expect(missingEnglishKeys(), isEmpty);
      expect(translate(Language.en, 'game.round', {'n': 3}), 'Round 3');
      expect(upper(Language.tr, 'isteğe bağlı'), 'İSTEĞE BAĞLI');
    });
  });
}
