import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/audio.dart';
import '../core/codes.dart';
import '../core/services.dart';
import '../core/skins.dart';
import 'theme.dart';

/// Enter a four-letter cheat code and see what it gave.
class CodeDialog extends StatefulWidget {
  const CodeDialog({super.key});

  @override
  State<CodeDialog> createState() => _CodeDialogState();
}

class _CodeDialogState extends State<CodeDialog> {
  final _text = TextEditingController();
  String _message = '';
  bool _good = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    if (_text.text.length != codeLength) return;
    final result = services.save.redeemCode(_text.text);
    final good = result is CodeAccepted;
    services.audio.play(good ? Sfx.buy : Sfx.denied);
    if (good) services.haptic(HapticKind.medium);
    setState(() {
      _good = good;
      _message = switch (result) {
        CodeAccepted(reward: CoinReward(:final coins)) => '+${formatCoins(coins)} coins!',
        CodeAccepted(reward: SkinReward(:final kind, :final id)) =>
          '${skinName(kind, id)} ${kind == SkinKind.planet ? 'planet' : kind == SkinKind.satellite ? 'satellite' : 'shots'} unlocked! Find it in Skins.',
        CodeAlreadyUsed() => 'Already used',
        CodeInvalid() => 'Not a valid code',
      };
      _text.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Enter code', style: TextStyle(fontWeight: FontWeight.w900)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _text,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            textAlign: TextAlign.center,
            textCapitalization: TextCapitalization.characters,
            maxLength: codeLength,
            style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 10),
            decoration: const InputDecoration(counterText: '', hintText: '····'),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[a-zA-Z]')),
              TextInputFormatter.withFunction((_, v) => v.copyWith(text: v.text.toUpperCase())),
            ],
            onChanged: (_) => setState(() => _message = ''),
            // Keeps the keyboard up, ready for another code.
            onEditingComplete: _submit,
          ),
          const SizedBox(height: 14),
          Semantics(
            liveRegion: true,
            child: Text(_message,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w800, color: _good ? Palette.green : Palette.red)),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        TextButton(
          onPressed: _text.text.length == codeLength ? _submit : null,
          child: const Text('Use code', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
      ],
    );
  }
}
