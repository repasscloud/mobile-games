# 06 · Kite Knight

![Kite Knight mockup](images/06-kite-knight.png)

## Elevator pitch
A small knight stands their ground on a road while monsters stream in from the right, some walking and some flying. The sword swings by itself. **Tap to hop**: hop over the ground monsters, and slash the flying ones at the top of the arc. Chain hops into combos for a coin multiplier, until the horde overwhelms you.

## Controls
- **Tap**: a short hop plus a slash.
- **Hold and release**: a high hop to reach high flyers or clear a group.
- The sword swings automatically on the ground (it hits anything in front).

## Core loop
1. Enemies approach from the right at varying heights.
2. Ground enemies get auto-slashed if you're standing still and your damage is high enough. Otherwise hop over them.
3. Flyers can only be hit mid-hop.
4. Every hit within 1 s of the last raises the **combo**, and the combo raises the coin multiplier.
5. Getting touched costs a heart. Overrun = run ends → shop.

## Enemies
| Enemy | Height | Note |
|---|---|---|
| Slime | Ground | Basic |
| Boar | Ground | Charges fast and must be hopped |
| Bat | Low air | Strike mid-hop |
| Hawk | High air | Needs a held high hop |
| Shield orc | Ground | Must be hit from above (land on it) |

## Upgrades
- **Sword**: length, damage, swing speed
- **Boots**: hop height and air time
- **Armour**: max hearts
- **Combo keeper**: a longer combo window
- **Coin multiplier**
- **Weapons** to unlock: spear (long reach), axe (cleave), boomerang (also hits behind)

## Economy
`coins = kill_value × (1 + combo × 0.1) × multiplier`. Combos make the biggest difference, which rewards skilled timing.

## Difficulty curve
Enemy speed and density rise with time, and mixed-height waves force you to choose. A mini-boss every 60 s.

## MVP scope (≈ 2 weeks)
- A simple platformer jump arc, an auto-swing hitbox in front of the knight, and enemies on 3 height bands.
- **Game feel matters most** here: hit-stop (freeze 50 ms on a hit), screen shake, and squash and stretch. That's why it's rated hardest.

## What makes it different
It's the most *skill*-based of the six. The timing creates "one more try" moments and makes it good to watch, which suits streaming and short-form video clips.

## Monetisation hooks
Rewarded ad: "Second wind" (revive with full hearts). Cosmetics: knight armour sets and sword trails.
