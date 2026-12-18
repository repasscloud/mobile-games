/// The local arcade top 10: who, how many points, which wave and when.
library;

class ScoreEntry {
  const ScoreEntry({required this.name, required this.score, required this.wave, required this.date});

  final String name;
  final int score;
  final int wave;
  final DateTime date;

  Map<String, dynamic> toJson() =>
      {'name': name, 'score': score, 'wave': wave, 'date': date.toIso8601String()};

  /// Null when the stored row is damaged.
  static ScoreEntry? fromJson(Object? j) {
    if (j is! Map) return null;
    final name = j['name'], score = j['score'], wave = j['wave'], date = j['date'];
    final when = date is String ? DateTime.tryParse(date) : null;
    if (name is! String || !HighScores.validName(name)) return null;
    if (score is! int || score <= 0 || wave is! int || when == null) return null;
    return ScoreEntry(name: name, score: score, wave: wave, date: when);
  }
}

class HighScores {
  static const size = 10;
  static const nameLength = 3;
  static const nameChars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
  static const defaultName = 'AAA';

  static final _name = RegExp(r'^[A-Z0-9]{3}$');
  static bool validName(String s) => _name.hasMatch(s);

  final List<ScoreEntry> _entries = [];
  List<ScoreEntry> get entries => List.unmodifiable(_entries);

  /// Where [score] would land (0 is first), or null if it misses the board.
  /// On a tie the score that was there first stays ahead.
  int? rankFor(int score) {
    if (score <= 0) return null;
    final better = _entries.where((e) => e.score >= score).length;
    return better < size ? better : null;
  }

  /// Adds [entry] if it makes the board, dropping the lowest row past [size].
  bool add(ScoreEntry entry) {
    final rank = rankFor(entry.score);
    if (rank == null) return false;
    _entries.insert(rank, entry);
    if (_entries.length > size) _entries.removeLast();
    return true;
  }

  List<Map<String, dynamic>> toJson() => [for (final e in _entries) e.toJson()];

  static HighScores fromJson(Object? j) {
    final board = HighScores();
    if (j is List) {
      for (final row in j) {
        final e = ScoreEntry.fromJson(row);
        if (e != null) board.add(e);
      }
    }
    return board;
  }
}
