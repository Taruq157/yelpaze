import 'models.dart';
import 'scoring.dart';

/// Seçili destelerin kartlarını birleştirir; aynı id'li kartlar bir kez alınır.
List<SpectrumCard> collectCards(List<Deck> decks, List<String> selectedIds) {
  final seen = <String>{};
  final out = <SpectrumCard>[];
  for (final deck in decks) {
    if (!selectedIds.contains(deck.id)) continue;
    for (final card in deck.cards) {
      if (seen.add(card.id)) out.add(card);
    }
  }
  return out;
}

/// Daha önce kullanılmamış rastgele bir kart çeker. Kartlar bittiyse
/// kullanılanlar listesi sıfırlanır.
({SpectrumCard card, List<String> usedIds}) drawCard(
  List<SpectrumCard> cards,
  List<String> usedIds, [
  Rng rng = defaultRng,
]) {
  if (cards.isEmpty) throw StateError('Deste boş: en az bir kart gerekli.');
  final used = usedIds.toSet();
  var pool = cards.where((c) => !used.contains(c.id)).toList();
  var nextUsed = usedIds;
  if (pool.isEmpty) {
    pool = cards;
    nextUsed = const [];
  }
  final idx = (rng() * pool.length).floor().clamp(0, pool.length - 1);
  final card = pool[idx];
  return (card: card, usedIds: [...nextUsed, card.id]);
}

Team _makeTeam(TeamId id, String name, List<String> players) => Team(
      id: id,
      name: name.trim().isEmpty ? 'Takım ${id.label}' : name.trim(),
      players: players.map((p) => p.trim()).where((p) => p.isNotEmpty).toList(),
    );

({String? clueGiver, Team team}) _pickClueGiver(Team team) {
  if (team.players.isEmpty) return (clueGiver: null, team: team);
  final idx = team.nextPlayerIndex % team.players.length;
  return (
    clueGiver: team.players[idx],
    team: team.copyWith(nextPlayerIndex: (idx + 1) % team.players.length),
  );
}

({Round round, Map<TeamId, Team> teams, List<String> usedCardIds}) _buildRound(
  Map<TeamId, Team> teams,
  List<String> usedCardIds,
  TeamId teamId,
  int number,
  bool isBonus,
  List<SpectrumCard> cards,
  Rng rng,
) {
  final drawn = drawCard(cards, usedCardIds, rng);
  final picked = _pickClueGiver(teams[teamId]!);
  return (
    round: Round(
      number: number,
      team: teamId,
      clueGiver: picked.clueGiver,
      card: drawn.card,
      target: generateTarget(rng),
      isBonus: isBonus,
    ),
    teams: {...teams, teamId: picked.team},
    usedCardIds: drawn.usedIds,
  );
}

GameState createGame(GameConfig config, List<SpectrumCard> cards, [Rng rng = defaultRng]) {
  final teams = {
    TeamId.a: _makeTeam(TeamId.a, config.teamNames[TeamId.a] ?? '', config.players[TeamId.a] ?? const []),
    TeamId.b: _makeTeam(TeamId.b, config.teamNames[TeamId.b] ?? '', config.players[TeamId.b] ?? const []),
  };
  final built = _buildRound(teams, const [], config.startingTeam, 1, false, cards, rng);
  return GameState(
    teams: built.teams,
    round: built.round,
    usedCardIds: built.usedCardIds,
    targetScore: config.targetScore,
    catchUp: config.catchUp,
  );
}

GameState lockNeedle(GameState s, double needle) =>
    s.copyWith(round: s.round.copyWith(needle: clampAngle(needle)));

GameState setOpponentGuess(GameState s, Direction guess) =>
    s.copyWith(round: s.round.copyWith(opponentGuess: guess));

/// Hedef puana ulaşan takımlardan puanı yüksek olan kazanır.
/// Eşitlikte oyun devam eder.
TeamId? determineWinner(Map<TeamId, Team> teams, int targetScore) {
  final a = teams[TeamId.a]!.score;
  final b = teams[TeamId.b]!.score;
  if (a < targetScore && b < targetScore) return null;
  if (a == b) return null;
  return a > b ? TeamId.a : TeamId.b;
}

/// Turu sonuçlandırır: puanları hesaplar, skorları ve kazananı günceller.
GameState resolveRound(GameState s) {
  final round = s.round;
  if (round.result != null) return s;
  final needle = round.needle;
  if (needle == null) throw StateError('İbre kilitlenmeden tur sonuçlandırılamaz.');

  final points = scoreGuess(round.target, needle);
  final oppPoints = scoreOpponentGuess(round.target, needle, round.opponentGuess);
  final opp = round.team.other;

  final result = RoundResult(
    roundNumber: round.number,
    team: round.team,
    cardId: round.card.id,
    target: round.target,
    needle: needle,
    points: points,
    opponentGuess: round.opponentGuess,
    opponentCorrect: oppPoints > 0,
    opponentPoints: oppPoints,
    bonusTurnEarned: s.catchUp && points == 4,
  );

  final teams = {
    ...s.teams,
    round.team: s.teams[round.team]!.copyWith(score: s.teams[round.team]!.score + points),
    opp: s.teams[opp]!.copyWith(score: s.teams[opp]!.score + oppPoints),
  };

  return s.copyWith(
    teams: teams,
    round: round.copyWith(result: result),
    history: [...s.history, result],
    winner: determineWinner(teams, s.targetScore),
  );
}

/// Bir sonraki turda oynayacak takım (bonus tur kuralı dahil).
({TeamId team, bool isBonus}) nextTeamFor(GameState s) {
  if (s.round.result?.bonusTurnEarned ?? false) return (team: s.round.team, isBonus: true);
  return (team: s.round.team.other, isBonus: false);
}

/// Yeni tura geçer. Oyun bittiyse durum değişmez.
GameState advanceRound(GameState s, List<SpectrumCard> cards, [Rng rng = defaultRng]) {
  if (s.winner != null) return s;
  if (s.round.result == null) throw StateError('Tur sonuçlanmadan sonraki tura geçilemez.');
  final next = nextTeamFor(s);
  final built = _buildRound(s.teams, s.usedCardIds, next.team, s.round.number + 1, next.isBonus, cards, rng);
  return s.copyWith(teams: built.teams, round: built.round, usedCardIds: built.usedCardIds);
}
