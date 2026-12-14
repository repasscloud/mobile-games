import 'dart:ui' show DisplayFeatureType;

import 'package:flutter/material.dart';

import '../core/audio.dart';
import '../core/services.dart';

class Palette {
  static const bg = Color(0xFF0E1430);
  static const bgDeep = Color(0xFF080B1C);
  static const panel = Color(0xFF161D3F);
  static const panelHi = Color(0xFF212A57);
  static const stroke = Color(0xFF3A4384);
  static const text = Color(0xFFEEF0FF);
  static const textDim = Color(0xFF9AA0C8);
  static const yellow = Color(0xFFFFD23F);
  static const teal = Color(0xFF4FD1C5);
  static const red = Color(0xFFFF4D5E);
  static const green = Color(0xFF7ED38A);
  static const purple = Color(0xFFB57CFF);
}

/// The RePass Cloud brand typeface.
const brandFont = 'Schibsted Grotesk';

ThemeData buildTheme() {
  final base = ThemeData(
    fontFamily: brandFont,
    brightness: Brightness.dark,
    useMaterial3: true,
    colorScheme: const ColorScheme.dark(
      primary: Palette.yellow,
      secondary: Palette.teal,
      surface: Palette.panel,
      onSurface: Palette.text,
      error: Palette.red,
    ),
    scaffoldBackgroundColor: Palette.bg,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: Palette.text, displayColor: Palette.text),
    dialogTheme: const DialogThemeData(
      backgroundColor: Palette.panel,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(24))),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Palette.yellow : Palette.textDim,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Palette.yellow.withValues(alpha: 0.35) : Palette.panelHi,
      ),
    ),
  );
}

const titleStyle = TextStyle(
  fontSize: 44,
  fontWeight: FontWeight.w900,
  letterSpacing: 4,
  color: Palette.text,
  height: 1.0,
);

String formatCoins(int v) {
  final s = v.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

void clickSound() => services.audio.play(Sfx.click);

/// A chunky rounded game button with a press animation.
class GameButton extends StatefulWidget {
  const GameButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.color = Palette.yellow,
    this.textColor = const Color(0xFF1A1630),
    this.big = false,
    this.width,
    this.sound = true,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color color;
  final Color textColor;
  final bool big;
  final double? width;
  final bool sound;

  @override
  State<GameButton> createState() => _GameButtonState();
}

class _GameButtonState extends State<GameButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final color = enabled ? widget.color : Palette.panelHi;
    final h = widget.big ? 64.0 : 52.0;
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTap: enabled
            ? () {
                if (widget.sound) clickSound();
                services.haptic(HapticKind.tick);
                widget.onTap!();
              }
            : null,
        child: AnimatedScale(
          scale: _down ? 0.95 : 1,
          duration: const Duration(milliseconds: 80),
          child: Container(
            width: widget.width,
            height: h,
            padding: const EdgeInsets.symmetric(horizontal: 22),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(h / 2),
              boxShadow: enabled
                  ? [
                      BoxShadow(color: Color.lerp(color, Colors.black, 0.45)!, offset: Offset(0, _down ? 2 : 5)),
                      BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 18),
                    ]
                  : null,
            ),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, color: enabled ? widget.textColor : Palette.textDim, size: widget.big ? 28 : 22),
                  const SizedBox(width: 10),
                ],
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      style: TextStyle(
                        color: enabled ? widget.textColor : Palette.textDim,
                        fontSize: widget.big ? 22 : 17,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A round icon button for top bars.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({super.key, required this.icon, required this.onTap, this.tooltip, this.size = 48});
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: GestureDetector(
        onTap: () {
          clickSound();
          services.haptic(HapticKind.tick);
          onTap();
        },
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: Palette.panel.withValues(alpha: 0.85),
            shape: BoxShape.circle,
            border: Border.all(color: Palette.stroke, width: 2),
          ),
          child: Icon(icon, color: Palette.text, size: size * 0.5),
        ),
      ),
    );
  }
}

/// A coin icon drawn in code.
class CoinIcon extends StatelessWidget {
  const CoinIcon({super.key, this.size = 22});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          center: Alignment(-0.35, -0.35),
          colors: [Color(0xFFFFF1A8), Palette.yellow, Color(0xFFD9A400)],
          stops: [0, 0.55, 1],
        ),
        border: Border.all(color: const Color(0xFFB08A2E), width: size * 0.08),
      ),
      alignment: Alignment.center,
      child: Container(
        width: size * 0.42,
        height: size * 0.42,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xAAB08A2E), width: size * 0.07),
        ),
      ),
    );
  }
}

class CoinLabel extends StatelessWidget {
  const CoinLabel(this.coins, {super.key, this.size = 20});
  final int coins;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CoinIcon(size: size * 1.15),
        SizedBox(width: size * 0.4),
        Text(
          formatCoins(coins),
          style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, color: Palette.text),
        ),
      ],
    );
  }
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color = Palette.panel,
    this.borderColor = Palette.stroke,
  });
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor, width: 2),
      ),
      child: child,
    );
  }
}

/// Keeps content clear of a hinge or fold that hides part of the screen
/// (dual-screen and foldable devices). On a seamless fold nothing changes.
class FoldSafe extends StatelessWidget {
  const FoldSafe({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    for (final f in mq.displayFeatures) {
      if (f.type == DisplayFeatureType.cutout) continue;
      final b = f.bounds;
      if (b.width <= 0 && b.height <= 0) continue; // seamless fold
      final size = mq.size;
      if (b.height >= size.height * 0.9 && b.width > 0) {
        // Vertical hinge: use the wider side.
        final leftW = b.left;
        final rightW = size.width - b.right;
        return Padding(
          padding: leftW >= rightW ? EdgeInsets.only(right: size.width - b.left) : EdgeInsets.only(left: b.right),
          child: child,
        );
      }
      if (b.width >= size.width * 0.9 && b.height > 0) {
        final topH = b.top;
        final bottomH = size.height - b.bottom;
        return Padding(
          padding: topH >= bottomH ? EdgeInsets.only(bottom: size.height - b.top) : EdgeInsets.only(top: b.bottom),
          child: child,
        );
      }
    }
    return child;
  }
}

/// A page with the space backdrop, a top bar and fold-safe content.
class SpaceScaffold extends StatelessWidget {
  const SpaceScaffold({super.key, required this.title, required this.child, this.trailing});
  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.3),
            radius: 1.2,
            colors: [Color(0xFF18204A), Palette.bg, Palette.bgDeep],
            stops: [0, 0.55, 1],
          ),
        ),
        child: SafeArea(
          child: FoldSafe(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    children: [
                      RoundIconButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: 'Back',
                        onTap: () => Navigator.of(context).maybePop(),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        // Shrink rather than wrap on narrow screens (a folded
                        // iPhone Duo leaves about 382pt beside its camera inset).
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            title,
                            maxLines: 1,
                            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 2),
                          ),
                        ),
                      ),
                      ?trailing,
                    ],
                  ),
                ),
                Expanded(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Route<T> fadeRoute<T>(Widget page) => PageRouteBuilder<T>(
  pageBuilder: (_, _, _) => page,
  transitionDuration: const Duration(milliseconds: 260),
  reverseTransitionDuration: const Duration(milliseconds: 200),
  transitionsBuilder: (_, a, _, child) => FadeTransition(
    opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
    child: child,
  ),
);
