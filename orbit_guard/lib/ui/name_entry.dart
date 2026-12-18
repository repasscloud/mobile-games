import 'dart:async';

import 'package:flutter/material.dart';

import '../core/high_scores.dart';
import '../core/services.dart';
import 'theme.dart';

/// Arcade-style entry of three letters for the top 10.
class NameEntry extends StatefulWidget {
  const NameEntry({
    super.key,
    required this.initial,
    required this.score,
    required this.rank,
    required this.onDone,
  });

  final String initial;
  final int score;

  /// Position on the board, counted from 0.
  final int rank;
  final ValueChanged<String> onDone;

  @override
  State<NameEntry> createState() => _NameEntryState();
}

class _NameEntryState extends State<NameEntry> {
  late final List<String> _letters = widget.initial.split('');

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: const EdgeInsets.all(22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('TOP 10 SCORE!',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 3, color: Palette.yellow)),
          ),
          const SizedBox(height: 6),
          Text('#${widget.rank + 1}  ·  ${formatCoins(widget.score)}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 18),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                for (var i = 0; i < HighScores.nameLength; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: _LetterPicker(
                      position: i + 1,
                      value: _letters[i],
                      onChanged: (v) => setState(() => _letters[i] = v),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          GameButton(
            label: 'DONE',
            icon: Icons.check_rounded,
            color: Palette.green,
            big: true,
            onTap: () => widget.onDone(_letters.join()),
          ),
        ],
      ),
    );
  }
}

/// One letter: tap or hold the arrows, or drag up and down.
class _LetterPicker extends StatefulWidget {
  const _LetterPicker({required this.position, required this.value, required this.onChanged});
  final int position;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  State<_LetterPicker> createState() => _LetterPickerState();
}

class _LetterPickerState extends State<_LetterPicker> {
  static const _dragStep = 26.0;
  Timer? _repeat;
  double _drag = 0;

  @override
  void dispose() {
    _repeat?.cancel();
    super.dispose();
  }

  void _step(int by) {
    const chars = HighScores.nameChars;
    services.haptic(HapticKind.tick);
    widget.onChanged(chars[(chars.indexOf(widget.value) + by) % chars.length]);
  }

  void _press(int by) {
    clickSound();
    _step(by);
    _release();
    _repeat = Timer(const Duration(milliseconds: 400), () {
      _repeat = Timer.periodic(const Duration(milliseconds: 90), (_) => _step(by));
    });
  }

  void _release() {
    _repeat?.cancel();
    _repeat = null;
  }

  void _dragged(DragUpdateDetails d) {
    _drag += d.delta.dy;
    while (_drag.abs() >= _dragStep) {
      _step(_drag < 0 ? 1 : -1);
      _drag -= _dragStep * _drag.sign;
    }
  }

  Widget _arrow(IconData icon, int by, String label) => Semantics(
        container: true,
        button: true,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _press(by),
          onTapUp: (_) => _release(),
          onTapCancel: _release,
          child: SizedBox(width: 72, height: 48, child: Icon(icon, size: 44, color: Palette.teal)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onVerticalDragStart: (_) => _drag = 0,
      onVerticalDragUpdate: _dragged,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _arrow(Icons.keyboard_arrow_up_rounded, 1, 'Letter ${widget.position}, next'),
          Container(
            width: 72,
            height: 80,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Palette.bgDeep,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Palette.stroke, width: 2),
            ),
            child: Text(widget.value,
                textScaler: TextScaler.noScaling,
                style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w900, height: 1.1)),
          ),
          _arrow(Icons.keyboard_arrow_down_rounded, -1, 'Letter ${widget.position}, previous'),
        ],
      ),
    );
  }
}
