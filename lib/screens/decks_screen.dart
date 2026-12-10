import 'package:flutter/material.dart';

import '../audio/feedback.dart';
import '../logic/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/glyphs.dart';
import '../widgets/ui.dart';

const _deckColors = [Palette.tomato, Palette.mustard, Palette.pink, Palette.violet, Palette.teal];

class _CardRow extends StatelessWidget {
  final SpectrumCard card;
  final VoidCallback? onEdit, onDelete;
  const _CardRow({required this.card, this.onEdit, this.onDelete});

  @override
  Widget build(BuildContext context) {
    final th = context.yt;
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      decoration: BoxDecoration(
        color: th.raised,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: th.border, width: 2),
      ),
      child: Row(children: [
        Expanded(
          child: Text.rich(
            TextSpan(children: [
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GlyphIcon(Glyph.dot, size: 13, fill: Palette.sky, outline: th.border),
                ),
              ),
              TextSpan(text: card.left),
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: GlyphIcon(Glyph.swap, size: 16, fill: th.textMuted),
                ),
              ),
              TextSpan(text: card.right),
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: GlyphIcon(Glyph.dot, size: 13, fill: Palette.pink, outline: th.border),
                ),
              ),
            ]),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: th.text, fontWeight: FontWeight.w700, fontSize: 15),
          ),
        ),
        if (onEdit != null)
          IconButton(
            tooltip: context.t('common.edit'),
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.edit_rounded, color: th.text, size: 20),
            onPressed: () {
              Fx.tap();
              Fx.play(Sfx.tap);
              onEdit!();
            },
          ),
        if (onDelete != null)
          IconButton(
            tooltip: context.t('common.delete'),
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.delete_rounded, color: th.primary, size: 20),
            onPressed: () {
              Fx.tap();
              Fx.play(Sfx.tap);
              onDelete!();
            },
          ),
      ]),
    );
  }
}

class DecksScreen extends StatefulWidget {
  const DecksScreen({super.key});

  @override
  State<DecksScreen> createState() => _DecksScreenState();
}

class _DecksScreenState extends State<DecksScreen> {
  final _left = TextEditingController();
  final _right = TextEditingController();
  String? _open;
  String? _editing;
  bool _error = false;

  @override
  void dispose() {
    _left.dispose();
    _right.dispose();
    super.dispose();
  }

  void _clear() {
    _left.clear();
    _right.clear();
    setState(() {
      _editing = null;
      _error = false;
    });
  }

  void _submit() {
    if (_left.text.trim().isEmpty || _right.text.trim().isEmpty) {
      setState(() => _error = true);
      return;
    }
    final app = context.appRead;
    if (_editing != null) {
      app.updateCard(_editing!, _left.text, _right.text);
    } else {
      app.addCard(_left.text, _right.text);
    }
    _clear();
  }

  void _startEdit(SpectrumCard c) {
    _left.text = c.left;
    _right.text = c.right;
    setState(() => _editing = c.id);
  }

  Future<void> _confirmDelete(SpectrumCard c) async {
    final ok = await confirmDialog(
      context,
      title: context.t('common.delete'),
      message: '${context.t('decks.deleteConfirm')}\n\n${c.left} ↔ ${c.right}',
      confirm: context.t('common.delete'),
    );
    if (ok && mounted) {
      context.appRead.removeCard(c.id);
      if (_editing == c.id) _clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final th = context.yt;
    final app = context.app;
    final cards = app.customCards;

    return Screen(
      scroll: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Header(title: context.t('decks.title')),
        Label(context.t('decks.custom')),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            YTextField(
              controller: _left,
              hint: context.t('decks.leftPlaceholder'),
              maxLength: 40,
              onChanged: (_) => _error ? setState(() => _error = false) : null,
            ),
            const SizedBox(height: 8),
            YTextField(
              controller: _right,
              hint: context.t('decks.rightPlaceholder'),
              maxLength: 40,
              onChanged: (_) => _error ? setState(() => _error = false) : null,
              onSubmitted: (_) => _submit(),
            ),
            if (_error)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(context.t('decks.invalid'), style: TextStyle(color: th.primary, fontWeight: FontWeight.w700)),
              ),
            const SizedBox(height: 12),
            Row(children: [
              if (_editing != null) ...[
                Expanded(
                  child: PopButton(
                    label: context.t('common.cancel'),
                    variant: ButtonVariant.surface,
                    large: false,
                    onPressed: _clear,
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: PopButton(
                  label: _editing != null ? context.t('common.save') : '+ ${context.t('decks.addCard')}',
                  variant: ButtonVariant.secondary,
                  large: false,
                  onPressed: _submit,
                ),
              ),
            ]),
            const SizedBox(height: 6),
            if (cards.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(context.t('decks.empty'),
                    textAlign: TextAlign.center, style: TextStyle(color: th.textMuted, fontWeight: FontWeight.w600)),
              )
            else
              for (final c in cards)
                Appear(
                  key: ValueKey(c.id),
                  slide: Offset.zero,
                  child: _CardRow(card: c, onEdit: () => _startEdit(c), onDelete: () => _confirmDelete(c)),
                ),
          ]),
        ),
        const SizedBox(height: 20),
        Label(context.t('decks.builtIn')),
        for (var i = 0; i < app.builtInDecks.length; i++) ...[
          _deckPanel(app.builtInDecks[i], _deckColors[i % _deckColors.length]),
          const SizedBox(height: 12),
        ],
      ]),
    );
  }

  Widget _deckPanel(Deck d, Color swatch) {
    final th = context.yt;
    final isOpen = _open == d.id;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(
          button: true,
          expanded: isOpen,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () {
              Fx.tap();
              Fx.play(Sfx.tap);
              setState(() => _open = isOpen ? null : d.id);
            },
            child: Row(children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: swatch,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: th.border, width: 2.5),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(context.t(d.name), style: TextStyle(color: th.text, fontSize: 18, fontWeight: FontWeight.w900)),
                  Text(context.t('deck.cardCount', {'count': d.cards.length}),
                      style: TextStyle(color: th.textMuted, fontWeight: FontWeight.w600)),
                ]),
              ),
              AnimatedRotation(
                turns: isOpen ? 0.5 : 0,
                duration: const Duration(milliseconds: 200),
                child: Icon(Icons.expand_more_rounded, color: th.text),
              ),
            ]),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: isOpen
              ? Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Column(children: [for (final c in d.cards) _CardRow(card: c)]),
                )
              : const SizedBox(width: double.infinity),
        ),
      ]),
    );
  }
}
