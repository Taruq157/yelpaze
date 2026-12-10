import 'package:flutter/material.dart';

import '../audio/feedback.dart';
import '../i18n/strings.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'glyphs.dart';

/// Tüm ekranların temeli: güvenli alan + tema arka planı.
class Screen extends StatelessWidget {
  final Widget child;
  final bool scroll;
  final EdgeInsets padding;

  const Screen({super.key, required this.child, this.scroll = false, this.padding = const EdgeInsets.symmetric(horizontal: 16)});

  @override
  Widget build(BuildContext context) {
    final body = scroll
        ? SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: padding.copyWith(bottom: padding.bottom + 32),
            child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: child)),
          )
        : Padding(
            padding: padding,
            child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: child)),
          );
    return Scaffold(backgroundColor: context.yt.bg, body: SafeArea(child: body));
  }
}

class Header extends StatelessWidget {
  final String title;
  const Header({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    final th = context.yt;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        RoundIconButton(
          icon: Icons.arrow_back_rounded,
          tooltip: context.t('common.back'),
          onTap: () => Navigator.of(context).maybePop(),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(title, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: display(26, th.text)),
        ),
        const SizedBox(width: 56),
      ]),
    );
  }
}

class RoundIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final double size;
  const RoundIconButton({super.key, required this.icon, required this.tooltip, required this.onTap, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final th = context.yt;
    return Semantics(
      button: true,
      label: tooltip,
      child: Material(
        color: th.surface,
        shape: CircleBorder(side: BorderSide(color: th.border, width: 3)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            Fx.tap();
            Fx.play(Sfx.tap);
            onTap();
          },
          child: SizedBox(width: size, height: size, child: Icon(icon, color: th.text, size: size * 0.5)),
        ),
      ),
    );
  }
}

enum ButtonVariant { primary, secondary, surface, teamA, teamB }

/// Kalın kenarlı, kaydırılmış gölgeli retro-pop buton. Basınca "içeri" girer.
class PopButton extends StatefulWidget {
  final String label;
  final String? sublabel;
  final VoidCallback? onPressed;
  final ButtonVariant variant;
  final bool large;

  /// Dokununca çalan ses; kendi sesi olan eylemlerde null verilir.
  final Sfx? sound;

  /// Yazının solunda / sağında çizilen simge.
  final Glyph? leading, trailing;

  const PopButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = ButtonVariant.primary,
    this.large = true,
    this.sublabel,
    this.sound = Sfx.tap,
    this.leading,
    this.trailing,
  });

  @override
  State<PopButton> createState() => _PopButtonState();
}

class _PopButtonState extends State<PopButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final th = context.yt;
    final disabled = widget.onPressed == null;
    final bg = switch (widget.variant) {
      ButtonVariant.primary => th.primary,
      ButtonVariant.secondary => th.secondary,
      ButtonVariant.surface => th.surface,
      ButtonVariant.teamA => th.teamA,
      ButtonVariant.teamB => th.teamB,
    };
    final fg = switch (widget.variant) {
      ButtonVariant.secondary => th.onSecondary,
      ButtonVariant.surface => th.text,
      _ => Colors.white,
    };
    final offset = widget.large ? 5.0 : 4.0;
    final radius = BorderRadius.circular(widget.large ? 18 : 14);

    return Semantics(
      button: true,
      enabled: !disabled,
      child: Opacity(
        opacity: disabled ? 0.45 : 1,
        child: GestureDetector(
          onTapDown: disabled ? null : (_) => setState(() => _down = true),
          onTapUp: disabled ? null : (_) => setState(() => _down = false),
          onTapCancel: disabled ? null : () => setState(() => _down = false),
          onTap: disabled
              ? null
              : () {
                  Fx.tap();
                  if (widget.sound != null) Fx.play(widget.sound!);
                  widget.onPressed!();
                },
          child: Padding(
            padding: EdgeInsets.only(right: offset, bottom: offset),
            child: Stack(clipBehavior: Clip.none, children: [
              Positioned(
                left: offset,
                top: offset,
                right: -offset,
                bottom: -offset,
                child: DecoratedBox(decoration: BoxDecoration(color: th.shadow, borderRadius: radius)),
              ),
              AnimatedContainer(
                duration: Duration(milliseconds: _down ? 70 : 160),
                curve: Curves.easeOut,
                transform: Matrix4.translationValues(_down ? offset : 0, _down ? offset : 0, 0),
                width: double.infinity,
                padding: widget.large
                    ? const EdgeInsets.symmetric(vertical: 16, horizontal: 20)
                    : const EdgeInsets.symmetric(vertical: 11, horizontal: 14),
                decoration: BoxDecoration(color: bg, borderRadius: radius, border: Border.all(color: th.border, width: 3)),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    if (widget.leading != null) ...[
                      GlyphIcon(widget.leading!, size: widget.large ? 22 : 17, fill: fg),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        widget.label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: fg,
                          fontSize: widget.large ? 21 : 16,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    if (widget.trailing != null) ...[
                      const SizedBox(width: 8),
                      GlyphIcon(widget.trailing!, size: widget.large ? 22 : 17, fill: fg),
                    ],
                  ]),
                  if (widget.sublabel != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(widget.sublabel!,
                          style: TextStyle(color: fg.withValues(alpha: 0.9), fontSize: 13, fontWeight: FontWeight.w600)),
                    ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Gölgeli kart paneli.
class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) {
    final th = context.yt;
    return Padding(
      padding: const EdgeInsets.only(right: 5, bottom: 5),
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(
          left: 5,
          top: 5,
          right: -5,
          bottom: -5,
          child: DecoratedBox(decoration: BoxDecoration(color: th.shadow, borderRadius: BorderRadius.circular(20))),
        ),
        Container(
          width: double.infinity,
          padding: padding,
          decoration: BoxDecoration(
            color: th.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: th.border, width: 3),
          ),
          child: child,
        ),
      ]),
    );
  }
}

class Label extends StatelessWidget {
  final String text;
  final EdgeInsets padding;
  const Label(this.text, {super.key, this.padding = const EdgeInsets.only(bottom: 6)});

  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: Text(
          upper(context.app.settings.language, text),
          style: TextStyle(color: context.yt.textMuted, fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 1),
        ),
      );
}

class Body extends StatelessWidget {
  final String text;
  const Body(this.text, {super.key});

  @override
  Widget build(BuildContext context) =>
      Text(text, style: TextStyle(color: context.yt.text, fontSize: 16, height: 1.4, fontWeight: FontWeight.w500));
}

/// Açık/kapalı anahtar satırı.
class ToggleRow extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  const ToggleRow({super.key, required this.label, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final th = context.yt;
    return Semantics(
      toggled: value,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Fx.tick();
          Fx.play(value ? Sfx.toggleOff : Sfx.toggleOn);
          onChanged(!value);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(children: [
            Expanded(child: Text(label, style: TextStyle(color: th.text, fontSize: 16, fontWeight: FontWeight.w500))),
            const SizedBox(width: 12),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 54,
              height: 32,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: value ? th.accent : th.raised,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: th.border, width: 3),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutBack,
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: th.border, width: 2),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Seçenekler arasında tek seçim.
class Segmented<T> extends StatelessWidget {
  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;
  const Segmented({super.key, required this.options, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final th = context.yt;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: th.raised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: th.border, width: 3),
      ),
      child: Row(children: [
        for (final (v, label) in options)
          Expanded(
            child: Semantics(
              selected: v == value,
              button: true,
              child: InkWell(
                onTap: () {
                  Fx.tick();
                  Fx.play(Sfx.tick);
                  onChanged(v);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  color: v == value ? th.secondary : Colors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  alignment: Alignment.center,
                  child: Text(label,
                      style: TextStyle(
                        color: v == value ? th.onSecondary : th.text,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      )),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

/// − sayı + kontrolü.
class NumberStepper extends StatelessWidget {
  final int value, min, max;
  final ValueChanged<int> onChanged;
  const NumberStepper({super.key, required this.value, required this.min, required this.max, required this.onChanged});

  Widget _btn(BuildContext context, IconData icon, String label, int next, bool disabled) {
    final th = context.yt;
    return Semantics(
      button: true,
      label: label,
      enabled: !disabled,
      child: Opacity(
        opacity: disabled ? 0.4 : 1,
        child: Material(
          color: th.secondary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: th.border, width: 3),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: disabled
                ? null
                : () {
                    Fx.tick();
                    Fx.play(Sfx.tap);
                    onChanged(next);
                  },
            child: SizedBox(width: 44, height: 44, child: Icon(icon, color: th.onSecondary, size: 24)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        _btn(context, Icons.remove_rounded, 'Azalt', (value - 1).clamp(min, max), value <= min),
        SizedBox(
          width: 64,
          child: Text('$value', textAlign: TextAlign.center, style: display(30, context.yt.text)),
        ),
        _btn(context, Icons.add_rounded, 'Artır', (value + 1).clamp(min, max), value >= max),
      ]);
}

/// Gecikmeli giriş animasyonu (kayarak/büyüyerek belirme).
class Appear extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;
  final Offset slide;
  final bool zoom;
  final Curve curve;

  const Appear({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 400),
    this.slide = const Offset(0, 0.25),
    this.zoom = false,
    this.curve = Curves.easeOutCubic,
  });

  @override
  State<Appear> createState() => _AppearState();
}

class _AppearState extends State<Appear> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.duration);

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = CurvedAnimation(parent: _c, curve: widget.curve);
    Widget child = FadeTransition(opacity: CurvedAnimation(parent: _c, curve: Curves.easeOut), child: widget.child);
    if (widget.zoom) {
      child = ScaleTransition(scale: a, child: child);
    } else {
      child = SlideTransition(position: Tween(begin: widget.slide, end: Offset.zero).animate(a), child: child);
    }
    return child;
  }
}

/// Onay penceresi.
Future<bool> confirmDialog(BuildContext context, {required String title, required String message, required String confirm}) async {
  final th = context.yt;
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: th.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: th.border, width: 3)),
      title: Text(title, style: display(22, th.text)),
      content: Text(message, style: TextStyle(color: th.text, fontSize: 16)),
      actions: [
        TextButton(
          onPressed: () {
            Fx.tap();
            Fx.play(Sfx.tap);
            Navigator.pop(ctx, false);
          },
          child: Text(context.t('common.cancel'), style: TextStyle(color: th.textMuted, fontWeight: FontWeight.w800)),
        ),
        TextButton(
          onPressed: () {
            Fx.tap();
            Fx.play(Sfx.tap);
            Navigator.pop(ctx, true);
          },
          child: Text(confirm, style: TextStyle(color: th.primary, fontWeight: FontWeight.w900)),
        ),
      ],
    ),
  );
  return res ?? false;
}

/// Temaya uygun metin kutusu.
class YTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final int? maxLength;
  final double fontSize;
  final FontWeight weight;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  const YTextField({
    super.key,
    required this.controller,
    required this.hint,
    this.maxLength,
    this.fontSize = 16,
    this.weight = FontWeight.w600,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final th = context.yt;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: th.border, width: 2),
    );
    return TextField(
      controller: controller,
      maxLength: maxLength,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: TextStyle(color: th.text, fontSize: fontSize, fontWeight: weight),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: th.textMuted, fontWeight: FontWeight.w500),
        filled: true,
        fillColor: th.raised,
        counterText: '',
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(borderSide: BorderSide(color: th.primary, width: 2.5)),
      ),
    );
  }
}
