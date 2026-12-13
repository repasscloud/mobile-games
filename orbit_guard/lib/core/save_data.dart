/// Persistent player data, stored as one JSON blob.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'skins.dart';
import 'upgrades.dart';

class SaveData {
  SaveData({
    this.coins = 0,
    Map<UpgradeId, int>? levels,
    this.bestWave = 0,
    this.bestScore = 0,
    this.totalKills = 0,
    this.runs = 0,
    Set<String>? owned,
    this.planet = 'terra',
    this.satellite = 'teal',
    this.bullet = 'white',
    this.sfx = true,
    this.music = true,
    this.haptics = true,
    this.seenTutorial = false,
  })  : levels = levels ?? {},
        owned = owned ?? {'planet:terra', 'satellite:teal', 'bullet:white'};

  int coins;
  final Map<UpgradeId, int> levels;
  int bestWave;
  int bestScore;
  int totalKills;
  int runs;

  /// Owned skins, as "kind:id".
  final Set<String> owned;
  String planet;
  String satellite;
  String bullet;
  bool sfx;
  bool music;
  bool haptics;
  bool seenTutorial;

  int level(UpgradeId id) => levels[id] ?? 0;

  RunConfig get runConfig => RunConfig.fromLevels(levels);

  Map<String, dynamic> toJson() => {
        'v': 1,
        'coins': coins,
        'levels': {for (final e in levels.entries) e.key.name: e.value},
        'bestWave': bestWave,
        'bestScore': bestScore,
        'totalKills': totalKills,
        'runs': runs,
        'owned': owned.toList()..sort(),
        'planet': planet,
        'satellite': satellite,
        'bullet': bullet,
        'sfx': sfx,
        'music': music,
        'haptics': haptics,
        'seenTutorial': seenTutorial,
      };

  factory SaveData.fromJson(Map<String, dynamic> j) {
    final lv = <UpgradeId, int>{};
    final rawLv = j['levels'];
    if (rawLv is Map) {
      for (final id in UpgradeId.values) {
        final v = rawLv[id.name];
        if (v is int) lv[id] = v.clamp(0, upgradeDef(id).maxLevel);
      }
    }
    final owned = <String>{'planet:terra', 'satellite:teal', 'bullet:white'};
    final rawOwned = j['owned'];
    if (rawOwned is List) owned.addAll(rawOwned.whereType<String>());
    T get<T>(String k, T fallback) {
      final v = j[k];
      return v is T ? v : fallback;
    }

    return SaveData(
      coins: get('coins', 0),
      levels: lv,
      bestWave: get('bestWave', 0),
      bestScore: get('bestScore', 0),
      totalKills: get('totalKills', 0),
      runs: get('runs', 0),
      owned: owned,
      planet: get('planet', 'terra'),
      satellite: get('satellite', 'teal'),
      bullet: get('bullet', 'white'),
      sfx: get('sfx', true),
      music: get('music', true),
      haptics: get('haptics', true),
      seenTutorial: get('seenTutorial', false),
    );
  }
}

/// Loads, holds and saves [SaveData]. Listeners are told about every change.
class SaveService extends ChangeNotifier {
  SaveService._(this._prefs, this.data);

  static const _key = 'orbit_guard_save_v1';

  final SharedPreferences? _prefs;
  SaveData data;

  static Future<SaveService> load() async {
    final prefs = await SharedPreferences.getInstance();
    var data = SaveData();
    final raw = prefs.getString(_key);
    if (raw != null) {
      try {
        data = SaveData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (e) {
        debugPrint('Save data unreadable, starting fresh: $e');
      }
    }
    return SaveService._(prefs, data);
  }

  /// An in-memory service for tests.
  factory SaveService.memory([SaveData? data]) => SaveService._(null, data ?? SaveData());

  Future<void> save() async {
    notifyListeners();
    await _prefs?.setString(_key, jsonEncode(data.toJson()));
  }

  void addCoins(int amount) {
    if (amount <= 0) return;
    data.coins += amount;
    save();
  }

  /// Buys the next level of [id]. Returns false if maxed or unaffordable.
  bool buyUpgrade(UpgradeId id) {
    final lvl = data.level(id);
    final cost = upgradeDef(id).costAt(lvl);
    if (cost == null || data.coins < cost) return false;
    data.coins -= cost;
    data.levels[id] = lvl + 1;
    save();
    return true;
  }

  bool owns(SkinKind kind, String id) => data.owned.contains('${kind.name}:$id');

  bool isEquipped(SkinKind kind, String id) => switch (kind) {
        SkinKind.planet => data.planet == id,
        SkinKind.satellite => data.satellite == id,
        SkinKind.bullet => data.bullet == id,
      };

  /// Buys (if needed and affordable) and equips a skin.
  bool buyOrEquip(SkinKind kind, String id, int cost) {
    if (!owns(kind, id)) {
      if (data.coins < cost) return false;
      data.coins -= cost;
      data.owned.add('${kind.name}:$id');
    }
    switch (kind) {
      case SkinKind.planet:
        data.planet = id;
      case SkinKind.satellite:
        data.satellite = id;
      case SkinKind.bullet:
        data.bullet = id;
    }
    save();
    return true;
  }

  void recordRun({required int wave, required int score, required int kills}) {
    data.runs++;
    data.totalKills += kills;
    if (wave > data.bestWave) data.bestWave = wave;
    if (score > data.bestScore) data.bestScore = score;
    save();
  }

  void update(void Function(SaveData d) change) {
    change(data);
    save();
  }

  void reset() {
    data = SaveData(sfx: data.sfx, music: data.music, haptics: data.haptics, seenTutorial: true);
    save();
  }
}
