/// Cosmetic skins: planets, satellites and bullet colours.
library;

import 'dart:ui';

enum SkinKind { planet, satellite, bullet }

class PlanetSkin {
  const PlanetSkin({
    required this.id,
    required this.name,
    required this.cost,
    required this.ocean,
    required this.oceanDark,
    required this.land,
    required this.glow,
    this.style = PlanetStyle.continents,
    this.codeOnly = false,
  });
  final String id;
  final String name;
  final int cost;
  final Color ocean;
  final Color oceanDark;
  final Color land;
  final Color glow;
  final PlanetStyle style;

  /// Unlocked by a cheat code, never sold.
  final bool codeOnly;
}

enum PlanetStyle { continents, bands, craters, cracks }

class ColorSkin {
  const ColorSkin({
    required this.id,
    required this.name,
    required this.cost,
    required this.color,
    required this.accent,
    this.codeOnly = false,
  });
  final String id;
  final String name;
  final int cost;
  final Color color;
  final Color accent;

  /// Unlocked by a cheat code, never sold.
  final bool codeOnly;
}

const planetSkins = <PlanetSkin>[
  PlanetSkin(
    id: 'terra',
    name: 'Terra',
    cost: 0,
    ocean: Color(0xFF3B7DDD),
    oceanDark: Color(0xFF1F4E9C),
    land: Color(0xFF7ED38A),
    glow: Color(0xFF6FB3FF),
  ),
  PlanetSkin(
    id: 'ember',
    name: 'Ember',
    cost: 600,
    ocean: Color(0xFFD9653B),
    oceanDark: Color(0xFF8E2F1C),
    land: Color(0xFFF2B36B),
    glow: Color(0xFFFF8A5B),
    style: PlanetStyle.craters,
  ),
  PlanetSkin(
    id: 'glacier',
    name: 'Glacier',
    cost: 1200,
    ocean: Color(0xFF8FD8F0),
    oceanDark: Color(0xFF3F8DB5),
    land: Color(0xFFF4FBFF),
    glow: Color(0xFFB8F0FF),
  ),
  PlanetSkin(
    id: 'nebula',
    name: 'Nebula',
    cost: 2500,
    ocean: Color(0xFF9B6BE0),
    oceanDark: Color(0xFF4C2B8F),
    land: Color(0xFFE59BF0),
    glow: Color(0xFFC79BFF),
    style: PlanetStyle.bands,
  ),
  PlanetSkin(
    id: 'magma',
    name: 'Magma',
    cost: 5000,
    ocean: Color(0xFF3A2A33),
    oceanDark: Color(0xFF17101A),
    land: Color(0xFFFF9C2E),
    glow: Color(0xFFFF6A2E),
    style: PlanetStyle.cracks,
  ),
  PlanetSkin(
    id: 'aurora',
    name: 'Aurora',
    cost: 0,
    ocean: Color(0xFF1FA88A),
    oceanDark: Color(0xFF123A5C),
    land: Color(0xFF9CFFCB),
    glow: Color(0xFF5CFFC4),
    style: PlanetStyle.bands,
    codeOnly: true,
  ),
];

const satelliteSkins = <ColorSkin>[
  ColorSkin(id: 'teal', name: 'Teal', cost: 0, color: Color(0xFF4FD1C5), accent: Color(0xFF8A90C8)),
  ColorSkin(id: 'gold', name: 'Gold', cost: 400, color: Color(0xFFFFD23F), accent: Color(0xFFB08A2E)),
  ColorSkin(id: 'rose', name: 'Rose', cost: 800, color: Color(0xFFFF6FA5), accent: Color(0xFF9A5C8F)),
  ColorSkin(id: 'lime', name: 'Lime', cost: 1500, color: Color(0xFFA6F25A), accent: Color(0xFF5E8F55)),
  ColorSkin(id: 'phantom', name: 'Phantom', cost: 0, color: Color(0xFFE8E4FF), accent: Color(0xFF6B4BD8), codeOnly: true),
];

const bulletSkins = <ColorSkin>[
  ColorSkin(id: 'white', name: 'Plasma', cost: 0, color: Color(0xFFFFFFFF), accent: Color(0xFF9FD8FF)),
  ColorSkin(id: 'cyan', name: 'Ion', cost: 300, color: Color(0xFF7DF9FF), accent: Color(0xFF2EC4E6)),
  ColorSkin(id: 'gold', name: 'Solar', cost: 700, color: Color(0xFFFFE27A), accent: Color(0xFFFF9F1C)),
  ColorSkin(id: 'magenta', name: 'Quark', cost: 1400, color: Color(0xFFFF8BF0), accent: Color(0xFFD13BDB)),
];

PlanetSkin planetSkin(String id) =>
    planetSkins.firstWhere((s) => s.id == id, orElse: () => planetSkins.first);
ColorSkin satelliteSkin(String id) =>
    satelliteSkins.firstWhere((s) => s.id == id, orElse: () => satelliteSkins.first);
ColorSkin bulletSkin(String id) =>
    bulletSkins.firstWhere((s) => s.id == id, orElse: () => bulletSkins.first);

/// Whether a skin can only come from a cheat code.
bool isCodeOnly(SkinKind kind, String id) => switch (kind) {
      SkinKind.planet => planetSkins.any((s) => s.id == id && s.codeOnly),
      SkinKind.satellite => satelliteSkins.any((s) => s.id == id && s.codeOnly),
      SkinKind.bullet => bulletSkins.any((s) => s.id == id && s.codeOnly),
    };

/// Display name of any skin.
String skinName(SkinKind kind, String id) => switch (kind) {
      SkinKind.planet => planetSkin(id).name,
      SkinKind.satellite => satelliteSkin(id).name,
      SkinKind.bullet => bulletSkin(id).name,
    };
