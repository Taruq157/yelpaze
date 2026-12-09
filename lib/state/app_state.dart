import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../i18n/strings.dart';
import '../logic/game.dart' as logic;
import '../logic/models.dart';
import '../logic/scoring.dart' as scoring;
import '../theme.dart';

const customDeckId = 'custom';

/// Turun ekrandaki aşaması:
/// handoff (İpucu Veren hedefe bakar) → guess (ibre) → opponent (sol/sağ) → reveal
enum Phase { handoff, guess, opponent, reveal }

class Settings {
  bool sound = true;
  bool haptics = true;
  bool catchUp = true;
  ThemeMode theme = ThemeMode.system;
  Language language = Language.tr;
  int defaultTargetScore = scoring.defaultTargetScore;
  Map<TeamId, String> lastTeamNames = {TeamId.a: '', TeamId.b: ''};
  List<String> lastDeckIds = ['genel', 'yemek', 'pop'];

  Map<String, dynamic> toJson() => {
        'sound': sound,
        'haptics': haptics,
        'catchUp': catchUp,
        'theme': theme.name,
        'language': language.name,
        'defaultTargetScore': defaultTargetScore,
        'lastTeamNames': {'A': lastTeamNames[TeamId.a], 'B': lastTeamNames[TeamId.b]},
        'lastDeckIds': lastDeckIds,
      };

  void load(Map<String, dynamic> j) {
    sound = j['sound'] as bool? ?? sound;
    haptics = j['haptics'] as bool? ?? haptics;
    catchUp = j['catchUp'] as bool? ?? catchUp;
    theme = ThemeMode.values.asNameMap()[j['theme']] ?? theme;
    language = Language.values.asNameMap()[j['language']] ?? language;
    defaultTargetScore = (j['defaultTargetScore'] as num?)?.toInt() ?? defaultTargetScore;
    final names = j['lastTeamNames'];
    if (names is Map) {
      lastTeamNames = {TeamId.a: '${names['A'] ?? ''}', TeamId.b: '${names['B'] ?? ''}'};
    }
    final decks = j['lastDeckIds'];
    if (decks is List) lastDeckIds = decks.map((e) => '$e').toList();
  }
}

/// Uygulamanın tüm durumu: ayarlar, özel kartlar ve süren oyun.
class AppState extends ChangeNotifier {
  static const _settingsKey = 'yelpaze.settings';
  static const _cardsKey = 'yelpaze.customCards';

  final SharedPreferences? _prefs;
  final List<Deck> builtInDecks;
  final Settings settings = Settings();
  List<SpectrumCard> customCards = [];

  GameState? game;
  Phase phase = Phase.handoff;

  /// Her yeni oyunda artar; ekranların sıfırdan kurulması için anahtar.
  int gameId = 0;
  List<SpectrumCard> _gameCards = [];
  GameConfig? _lastConfig;

  AppState({required this.builtInDecks, SharedPreferences? prefs}) : _prefs = prefs {
    final s = prefs?.getString(_settingsKey);
    if (s != null) {
      try {
        settings.load(jsonDecode(s) as Map<String, dynamic>);
      } catch (_) {}
    }
    final c = prefs?.getString(_cardsKey);
    if (c != null) {
      try {
        customCards = (jsonDecode(c) as List).map((e) => SpectrumCard.fromJson(e as Map<String, dynamic>)).toList();
      } catch (_) {}
    }
  }

  static Future<AppState> load() async {
    final raw = await rootBundle.loadString('assets/data/cards.json');
    final decks = ((jsonDecode(raw) as Map<String, dynamic>)['decks'] as List)
        .map((d) => Deck.fromJson(d as Map<String, dynamic>))
        .toList();
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {}
    return AppState(builtInDecks: decks, prefs: prefs);
  }

  List<Deck> get allDecks => [...builtInDecks, Deck(id: customDeckId, name: 'deck.custom', cards: customCards)];

  String t(String key, [Map<String, Object> params = const {}]) => translate(settings.language, key, params);

  YTheme themeFor(Brightness platform) {
    final dark = settings.theme == ThemeMode.dark || (settings.theme == ThemeMode.system && platform == Brightness.dark);
    return dark ? YTheme.darkTheme : YTheme.light;
  }

  // ---- Ayarlar ----
  void updateSettings(void Function(Settings s) change) {
    change(settings);
    _prefs?.setString(_settingsKey, jsonEncode(settings.toJson()));
    notifyListeners();
  }

  // ---- Özel kartlar ----
  void _saveCards() {
    _prefs?.setString(_cardsKey, jsonEncode(customCards.map((c) => c.toJson()).toList()));
    notifyListeners();
  }

  void addCard(String left, String right) {
    final id = 'custom-${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-${math.Random().nextInt(1 << 20)}';
    customCards = [...customCards, SpectrumCard(id: id, left: left.trim(), right: right.trim())];
    _saveCards();
  }

  void updateCard(String id, String left, String right) {
    customCards = [
      for (final c in customCards) c.id == id ? c.copyWith(left: left.trim(), right: right.trim()) : c,
    ];
    _saveCards();
  }

  void removeCard(String id) {
    customCards = customCards.where((c) => c.id != id).toList();
    _saveCards();
  }

  // ---- Oyun ----
  void startGame(GameConfig config, List<SpectrumCard> cards) {
    _gameCards = cards;
    _lastConfig = config;
    game = logic.createGame(config, cards);
    gameId++;
    phase = Phase.handoff;
    notifyListeners();
  }

  /// Aynı ayarlarla yeniden başlatır; kaybeden takım başlar.
  void restart() {
    final cfg = _lastConfig;
    if (cfg == null) return;
    final starting = game?.winner == TeamId.a ? TeamId.b : TeamId.a;
    startGame(cfg.copyWith(startingTeam: starting), _gameCards);
  }

  void setPhase(Phase p) {
    phase = p;
    notifyListeners();
  }

  void lock(double needle) {
    if (game == null) return;
    game = logic.lockNeedle(game!, needle);
    phase = Phase.opponent;
    notifyListeners();
  }

  void guessSide(Direction d) {
    if (game == null) return;
    game = logic.resolveRound(logic.setOpponentGuess(game!, d));
    phase = Phase.reveal;
    notifyListeners();
  }

  void nextRound() {
    if (game == null) return;
    game = logic.advanceRound(game!, _gameCards);
    phase = Phase.handoff;
    notifyListeners();
  }

  void quit() {
    game = null;
    phase = Phase.handoff;
    notifyListeners();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static AppState read(BuildContext context) =>
      (context.getElementForInheritedWidgetOfExactType<AppScope>()!.widget as AppScope).notifier!;
}

extension AppContext on BuildContext {
  AppState get app => AppScope.of(this);
  AppState get appRead => AppScope.read(this);
  YTheme get yt => AppScope.of(this).themeFor(MediaQuery.platformBrightnessOf(this));
  String t(String key, [Map<String, Object> params = const {}]) => AppScope.of(this).t(key, params);
}
