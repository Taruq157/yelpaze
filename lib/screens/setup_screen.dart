import 'package:flutter/material.dart';

import '../audio/feedback.dart';
import '../logic/game.dart';
import '../logic/models.dart';
import '../logic/scoring.dart';
import '../state/app_state.dart';
import '../widgets/glyphs.dart';
import '../widgets/ui.dart';
import 'game_screen.dart';

List<String> _splitPlayers(String s) => s.split(',').map((p) => p.trim()).where((p) => p.isNotEmpty).toList();

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  late final TextEditingController _nameA, _nameB;
  final _playersA = TextEditingController();
  final _playersB = TextEditingController();
  late int _targetScore;
  late bool _catchUp;
  late List<String> _deckIds;

  @override
  void initState() {
    super.initState();
    final app = context.appRead;
    final s = app.settings;
    _nameA = TextEditingController(text: s.lastTeamNames[TeamId.a]!.isNotEmpty ? s.lastTeamNames[TeamId.a] : app.t('setup.teamA'));
    _nameB = TextEditingController(text: s.lastTeamNames[TeamId.b]!.isNotEmpty ? s.lastTeamNames[TeamId.b] : app.t('setup.teamB'));
    _targetScore = s.defaultTargetScore;
    _catchUp = s.catchUp;
    _deckIds = [...s.lastDeckIds];
  }

  @override
  void dispose() {
    for (final c in [_nameA, _nameB, _playersA, _playersB]) {
      c.dispose();
    }
    super.dispose();
  }

  void _start(List<SpectrumCard> cards) {
    if (cards.isEmpty) return;
    final app = context.appRead;
    app.updateSettings((s) {
      s.lastTeamNames = {TeamId.a: _nameA.text, TeamId.b: _nameB.text};
      s.lastDeckIds = [..._deckIds];
    });
    app.startGame(
      GameConfig(
        teamNames: {TeamId.a: _nameA.text, TeamId.b: _nameB.text},
        players: {TeamId.a: _splitPlayers(_playersA.text), TeamId.b: _splitPlayers(_playersB.text)},
        targetScore: _targetScore,
        catchUp: _catchUp,
      ),
      cards,
    );
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const GameScreen()));
  }

  Widget _teamPanel(TeamId id, TextEditingController name, TextEditingController players) {
    final th = context.yt;
    final isA = id == TeamId.a;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: th.teamColor(isA),
              shape: BoxShape.circle,
              border: Border.all(color: th.border, width: 2),
            ),
          ),
          const SizedBox(width: 8),
          Label(context.t(isA ? 'setup.teamA' : 'setup.teamB'), padding: EdgeInsets.zero),
        ]),
        const SizedBox(height: 8),
        YTextField(controller: name, hint: context.t('setup.teamName'), maxLength: 20, fontSize: 20, weight: FontWeight.w900),
        const SizedBox(height: 10),
        Label(context.t('setup.players')),
        YTextField(controller: players, hint: context.t('setup.playersPlaceholder')),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final th = context.yt;
    final app = context.app;
    final decks = app.allDecks;
    final cards = collectCards(decks, _deckIds);

    return Screen(
      scroll: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Header(title: context.t('setup.title')),
        _teamPanel(TeamId.a, _nameA, _playersA),
        const SizedBox(height: 14),
        _teamPanel(TeamId.b, _nameB, _playersB),
        const SizedBox(height: 14),
        Panel(
          child: Column(children: [
            Row(children: [
              Expanded(child: Label(context.t('setup.targetScore'), padding: EdgeInsets.zero)),
              NumberStepper(
                value: _targetScore,
                min: minTargetScore,
                max: maxTargetScore,
                onChanged: (v) => setState(() => _targetScore = v),
              ),
            ]),
            const SizedBox(height: 4),
            ToggleRow(label: context.t('setup.catchUp'), value: _catchUp, onChanged: (v) => setState(() => _catchUp = v)),
          ]),
        ),
        const SizedBox(height: 14),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Label(context.t('setup.decks')),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final d in decks)
                _DeckChip(
                  name: context.t(d.name),
                  count: context.t('deck.cardCount', {'count': d.cards.length}),
                  on: _deckIds.contains(d.id),
                  disabled: d.cards.isEmpty,
                  onTap: () => setState(() {
                    _deckIds.contains(d.id) ? _deckIds.remove(d.id) : _deckIds.add(d.id);
                  }),
                ),
            ]),
            if (cards.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(context.t('setup.noCards'), style: TextStyle(color: th.primary, fontWeight: FontWeight.w700)),
              ),
          ]),
        ),
        const SizedBox(height: 14),
        PopButton(
          label: context.t('setup.start'),
          sublabel: context.t('deck.cardCount', {'count': cards.length}),
          onPressed: cards.isEmpty ? null : () => _start(cards),
        ),
      ]),
    );
  }
}

class _DeckChip extends StatelessWidget {
  final String name, count;
  final bool on, disabled;
  final VoidCallback onTap;
  const _DeckChip({required this.name, required this.count, required this.on, required this.disabled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final th = context.yt;
    final fg = on ? th.onSecondary : th.text;
    return Semantics(
      checked: on,
      enabled: !disabled,
      child: Opacity(
        opacity: disabled ? 0.4 : 1,
        child: Material(
          color: on ? th.secondary : th.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: th.border, width: 2),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: disabled
                ? null
                : () {
                    Fx.tap();
                    Fx.play(Sfx.tap);
                    onTap();
                  },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Row(mainAxisSize: MainAxisSize.min, children: [
                  if (on) ...[
                    GlyphIcon(Glyph.check, size: 15, fill: fg),
                    const SizedBox(width: 5),
                  ],
                  Text(name, style: TextStyle(color: fg, fontWeight: FontWeight.w900, fontSize: 15)),
                ]),
                Text(count,
                    style: TextStyle(color: on ? th.onSecondary : th.textMuted, fontWeight: FontWeight.w600, fontSize: 12)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
