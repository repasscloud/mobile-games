# 01 · Last Lantern

![Last Lantern mockup](images/01-last-lantern.png)

## Elevator pitch
You are the keeper of the last lighthouse. Shadow creatures crawl in from the dark on **every side**. Your only weapon is the lantern's beam: drag to sweep it, and anything it touches burns. The lantern burns **oil**, which is both your ammo and your clock, and kills refill it.

## Controls
- **Drag anywhere**: the beam points toward your finger, with slight smoothing so it feels heavy.
- No fire button. The beam is always on.

## Core loop
1. Shadows spawn at the screen edges and walk toward the lighthouse.
2. A shadow in the beam takes damage over time, turns orange, then pops into coins.
3. The oil gauge drains constantly. Each kill refills a little.
4. The run ends when **oil hits 0** (the light goes out) or **3 shadows reach the tower**.
5. Coins × multiplier → shop → next night.

## Enemies
| Enemy | Behaviour | Counter |
|---|---|---|
| Wisp | Slow, walks straight in | Anything |
| Runner | Fast and low HP; comes in packs | Sweep fast |
| Moth | Flying; *attracted* to the beam and zig-zags | Keep the beam on it |
| Brute | High HP; shrugs off a short burn | Hold the beam steady on it |
| Splitter | Splits into 3 wisps when killed | Wide-beam upgrade |

## Upgrades (permanent, bought with coins)
- **Beam width**: wider cone
- **Beam heat**: damage per second
- **Oil tank**: max oil
- **Efficient wick**: slower oil drain
- **Coin multiplier**: x1.0 → x1.25 → x1.5 …
- **Second lens** (late game): a second beam at 180°

## Economy
`coins = base_per_kill × enemy_tier × multiplier`. A streak bonus (kills within 1 s of each other) temporarily adds +0.5x to the multiplier, which rewards smooth sweeps.

## Difficulty curve
Each "night" lasts until you fail. Every 15 s: spawn rate +10%, enemy HP +6%. Brutes appear after 45 s and Splitters after 90 s.

## MVP scope (≈ 1 week)
- One scene, with the tower at the centre.
- Beam collision is an angle check: `abs(angle(enemy) − beamAngle) < halfWidth && dist < range`. There's no raycasting.
- 3 enemy types, 5 upgrades, and one particle effect (embers).

## What makes it different
The weapon *is* the timer. Greedy players hold the beam on a Brute and watch their oil drop, a small risk/reward choice in a one-thumb game. It's also atmospheric: darkness plus warm light gives it a recognisable look with very little art.

## Monetisation hooks
Rewarded ad: "Relight the lantern" (revive with 50% oil). Cosmetics: lighthouse skins and beam colours.
