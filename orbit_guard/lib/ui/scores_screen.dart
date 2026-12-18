import 'package:flutter/material.dart';

import '../core/high_scores.dart';
import '../core/services.dart';
import 'theme.dart';

/// The local top 10.
class ScoresScreen extends StatelessWidget {
  const ScoresScreen({super.key});

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  static String formatDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

  @override
  Widget build(BuildContext context) {
    final entries = services.save.data.scores.entries;
    return SpaceScaffold(
      title: 'TOP 10',
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (entries.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(bottom: 14),
                  child: Text('No scores yet. Play a run to get on the board.',
                      textAlign: TextAlign.center, style: TextStyle(color: Palette.textDim, fontSize: 16)),
                ),
              for (var i = 0; i < HighScores.size; i++) _row(i, i < entries.length ? entries[i] : null),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(int i, ScoreEntry? e) {
    const figures = [FontFeature.tabularFigures()];
    final color = e == null ? Palette.stroke : (i == 0 ? Palette.yellow : Palette.text);
    return MergeSemantics(
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: Palette.panel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: i == 0 && e != null ? Palette.yellow : Palette.stroke, width: 2),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 36,
              child: Text('${i + 1}',
                  style: const TextStyle(color: Palette.textDim, fontSize: 17, fontWeight: FontWeight.w800)),
            ),
            Text(e?.name ?? '---',
                style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 4)),
            const SizedBox(width: 12),
            Expanded(
              child: e == null
                  ? const SizedBox(height: 42)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(formatCoins(e.score),
                              style: TextStyle(
                                  color: color, fontSize: 20, fontWeight: FontWeight.w900, fontFeatures: figures)),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Wave ${e.wave}  ·  ${formatDate(e.date)}',
                              style: const TextStyle(color: Palette.textDim, fontSize: 13)),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
