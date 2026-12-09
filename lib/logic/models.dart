/// Oyunun saf veri modelleri (UI'dan bağımsız).
library;

enum TeamId {
  a,
  b;

  TeamId get other => this == TeamId.a ? TeamId.b : TeamId.a;
  String get label => this == TeamId.a ? 'A' : 'B';
}

enum Direction { left, right }

/// 0 ile 1 arasında sayı döndüren rastgele sayı üreteci (testlerde sabitlenebilir).
typedef Rng = double Function();

class SpectrumCard {
  final String id;
  final String left;
  final String right;

  const SpectrumCard({required this.id, required this.left, required this.right});

  factory SpectrumCard.fromJson(Map<String, dynamic> j) =>
      SpectrumCard(id: j['id'] as String, left: j['left'] as String, right: j['right'] as String);

  Map<String, dynamic> toJson() => {'id': id, 'left': left, 'right': right};

  SpectrumCard copyWith({String? left, String? right}) =>
      SpectrumCard(id: id, left: left ?? this.left, right: right ?? this.right);
}

class Deck {
  final String id;

  /// i18n anahtarı (ör. "deck.genel").
  final String name;
  final List<SpectrumCard> cards;

  const Deck({required this.id, required this.name, required this.cards});

  factory Deck.fromJson(Map<String, dynamic> j) => Deck(
        id: j['id'] as String,
        name: j['name'] as String,
        cards: (j['cards'] as List).map((c) => SpectrumCard.fromJson(c as Map<String, dynamic>)).toList(),
      );
}

class Team {
  final TeamId id;
  final String name;
  final List<String> players;
  final int score;

  /// Bir sonraki İpucu Veren'in [players] içindeki sırası.
  final int nextPlayerIndex;

  const Team({
    required this.id,
    required this.name,
    required this.players,
    this.score = 0,
    this.nextPlayerIndex = 0,
  });

  Team copyWith({int? score, int? nextPlayerIndex}) => Team(
        id: id,
        name: name,
        players: players,
        score: score ?? this.score,
        nextPlayerIndex: nextPlayerIndex ?? this.nextPlayerIndex,
      );
}

class RoundResult {
  final int roundNumber;
  final TeamId team;
  final String cardId;
  final double target;
  final double needle;
  final int points;
  final Direction? opponentGuess;
  final bool opponentCorrect;
  final int opponentPoints;
  final bool bonusTurnEarned;

  const RoundResult({
    required this.roundNumber,
    required this.team,
    required this.cardId,
    required this.target,
    required this.needle,
    required this.points,
    required this.opponentGuess,
    required this.opponentCorrect,
    required this.opponentPoints,
    required this.bonusTurnEarned,
  });
}

const _unset = Object();

class Round {
  final int number;
  final TeamId team;
  final String? clueGiver;
  final SpectrumCard card;

  /// Hedefin merkezi, derece (0 = sol uç, 180 = sağ uç).
  final double target;
  final double? needle;
  final Direction? opponentGuess;
  final bool isBonus;
  final RoundResult? result;

  const Round({
    required this.number,
    required this.team,
    required this.clueGiver,
    required this.card,
    required this.target,
    this.needle,
    this.opponentGuess,
    this.isBonus = false,
    this.result,
  });

  Round copyWith({double? target, Object? needle = _unset, Object? opponentGuess = _unset, RoundResult? result}) =>
      Round(
        number: number,
        team: team,
        clueGiver: clueGiver,
        card: card,
        target: target ?? this.target,
        needle: identical(needle, _unset) ? this.needle : needle as double?,
        opponentGuess: identical(opponentGuess, _unset) ? this.opponentGuess : opponentGuess as Direction?,
        isBonus: isBonus,
        result: result ?? this.result,
      );
}

class GameConfig {
  final Map<TeamId, String> teamNames;
  final Map<TeamId, List<String>> players;
  final int targetScore;
  final bool catchUp;
  final TeamId startingTeam;

  const GameConfig({
    required this.teamNames,
    required this.players,
    required this.targetScore,
    required this.catchUp,
    this.startingTeam = TeamId.a,
  });

  GameConfig copyWith({TeamId? startingTeam}) => GameConfig(
        teamNames: teamNames,
        players: players,
        targetScore: targetScore,
        catchUp: catchUp,
        startingTeam: startingTeam ?? this.startingTeam,
      );
}

class GameState {
  final Map<TeamId, Team> teams;
  final Round round;
  final List<String> usedCardIds;
  final int targetScore;
  final bool catchUp;
  final TeamId? winner;
  final List<RoundResult> history;

  const GameState({
    required this.teams,
    required this.round,
    required this.usedCardIds,
    required this.targetScore,
    required this.catchUp,
    this.winner,
    this.history = const [],
  });

  GameState copyWith({
    Map<TeamId, Team>? teams,
    Round? round,
    List<String>? usedCardIds,
    Object? winner = _unset,
    List<RoundResult>? history,
  }) =>
      GameState(
        teams: teams ?? this.teams,
        round: round ?? this.round,
        usedCardIds: usedCardIds ?? this.usedCardIds,
        targetScore: targetScore,
        catchUp: catchUp,
        winner: identical(winner, _unset) ? this.winner : winner as TeamId?,
        history: history ?? this.history,
      );
}
